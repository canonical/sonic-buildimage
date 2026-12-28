#!/bin/bash
# Trigger for collect.sh: run, on the switch, the host-side commands that reach into the containers in ROCKDEPS_CTRS
# (docker_image_ctl.j2, show, update-containers, debug_info, config syslog, fast-reboot; see host-callers.sh).
# Usage (on the switch): sudo [ROCKDEPS_CTRS=a,b] bash hostcmds.sh  (default batch 1; ROCKDEPS_DRYRUN=1 prints the list)
# Needs: SONiC host with those containers running.
IFS=, read -r -a ctrs <<< "${ROCKDEPS_CTRS:-database,radv,eventd,mgmt-framework}"
if [ -n "${ROCKDEPS_DRYRUN:-}" ]; then echo "ctrs=${ctrs[*]}"; grep -E "^(has|    docker|show)" "$0"; exit 0; fi
has() { [[ " ${ctrs[*]} " == *" $1 "* ]]; }
set -x

show services >/dev/null 2>&1
update-containers >/dev/null 2>&1

for c in "${ctrs[@]}"; do
    docker exec -i "$c" ps aux >/dev/null                     # show services
    timeout 5s docker exec "$c" echo success >/dev/null       # fast-reboot
    docker exec -i "$c" pebble services >/dev/null            # utilities_common/cli.py
    docker exec -i "$c" pgrep -x -c pebble >/dev/null         # docker_image_ctl.j2 readiness
    docker exec -i "$c" pebble signal HUP rsyslogd >/dev/null # config syslog
    docker exec -t "$c" bash -c "cat /etc/resolv.conf >/dev/null"
    docker exec "$c" touch /tmp/rockdeps-probe                # generate_dump
    docker exec "$c" mkdir -p /tmp/rockdeps-probe.d
    docker exec -i "$c" rm -rf /tmp/rockdeps-probe /tmp/rockdeps-probe.d
    docker exec -i "$c" kill -0 1                             # config syslog (kill -s SIGHUP <pid>)
done

if has database; then
    docker exec -i database sonic-db-cli PING >/dev/null
    docker exec -i database sysctl -n net.ipv4.ip_forward >/dev/null
    docker exec -i database sed --version >/dev/null
    docker exec -i database ip addr show eth0 >/dev/null
    docker exec -i database redis-cli -n 1 hgetall VIDTORID >/dev/null
    docker exec -i database redis-dump -H 127.0.0.1 -p 6379 -d 4 -y >/dev/null
fi
has eventd && docker exec -i eventd ls /etc/rsyslog.d/rsyslog_plugin_conf >/dev/null
# batch 2A: show commands that reach into teamd/nat/sflow/macsec
has teamd && { show interfaces portchannel; teamshow; } >/dev/null 2>&1
has nat && { show nat config; show nat translations; show nat statistics; } >/dev/null 2>&1
has sflow && { show sflow; show sflow interface; } >/dev/null 2>&1
has macsec && { show macsec; } >/dev/null 2>&1
# batch 2B: show commands and probes that reach into lldp/snmp/syncd/sysmgr
has lldp && { show lldp table; show lldp neighbors; docker exec -i lldp lldpcli show neighbors detail
    docker exec lldp lldpctl -f json                                       # teamd_increase_retry_count.py
    for w in statistics configuration interfaces; do docker exec lldp lldpcli show $w; done; } >/dev/null 2>&1  # generate_dump
if has snmp; then
    comm=$(sonic-db-cli CONFIG_DB keys 'SNMP_COMMUNITY|*' 2>/dev/null | head -1 | cut -d'|' -f2); comm=${comm:-public}
    snmpaddr=$(docker exec snmp cat /etc/snmp/snmpd.conf 2>/dev/null | sed -n 's/^agentAddress udp:\[\{0,1\}\([0-9.]*\)\]\{0,1\}:.*/\1/p' | head -1); snmpaddr=${snmpaddr:-127.0.0.1}
    { show runningconfiguration snmp; show snmpagentaddress; show snmptrap; } >/dev/null 2>&1
    docker exec snmp bash -c 'command -v supervisorctl >/dev/null; pebble services snmp-subagent' >/dev/null 2>&1  # monit_snmp
    docker exec -i snmp snmpget -v2c -c "$comm" "$snmpaddr" 1.3.6.1.2.1.1.1.0 >/dev/null 2>&1
    snmpget -v2c -c "$comm" "$snmpaddr" 1.3.6.1.2.1.1.5.0 >/dev/null 2>&1   # host -> snmpd in the container
fi
has syncd && { bcmcmd 'ps' ; bcmcmd 'bsh -c SOC'; docker exec -i syncd saidump; show platform summary  # generate_dump
    docker exec -i syncd /bin/sync                                         # syncd.sh stop
    docker exec syncd test -f /usr/bin/vnet_route_check.py                 # vnet_route_check.py
    docker exec syncd bash -c 'command -v saidump.sh syncd_request_shutdown'; } >/dev/null 2>&1  # generate_dump, reboot
has sysmgr && { docker exec -i sysmgr pebble services rebootbackend; } >/dev/null 2>&1
# batch 2C: show commands and probes that reach into swss/bgp/dhcp_relay (host-callers-2c.txt)
has swss && { show interfaces status; show arp; show ndp; show ip route summary; show vlan brief; swssloglevel -p
    docker exec -i swss /usr/bin/orchagent_restart_check -n -s -w 2000 -r 5; docker exec swss pgrep -x -c pebble  # warm-reboot (-n: no freeze), arp_update_checker
    docker exec swss test -f /ready; docker exec -i swss pebble services ndppd; docker exec swss bash -c 'grep -c . /usr/bin/arp_update'; } >/dev/null 2>&1
has bgp && { show ip bgp summary; show ipv6 bgp summary; show runningconfiguration bgp; show ip route; TSC; vtysh -c 'show version'
    docker exec -i bgp vtysh -c 'show running-config'; docker exec bgp cat /etc/frr/bgpd.conf                  # generate_dump, show runningconfiguration
    docker exec bgp bash -c 'command -v pkill' ; } >/dev/null 2>&1                                             # bgp.sh / sonic-installer pkill -9 zebra/bgpd
has dhcp_relay && { show dhcp_relay ipv4 helper; show dhcp_relay ipv6 destination; show dhcp_relay ipv4 counter; show dhcp_relay ipv6 counter
    docker exec -i dhcp_relay pebble services; } >/dev/null 2>&1
# batch 2D: show commands and probes that reach into pmon (host-callers-2d.txt)
has pmon && { show platform summary; show platform syseeprom; show platform fan; show platform psustatus
    show platform temperature; show platform ssdhealth; show platform pcieinfo; show interfaces transceiver presence
    docker exec -i pmon sensors; docker exec -i pmon ls /usr/bin/platform_sensors.py
    docker exec -i pmon sh -c 'echo ok'; docker exec -i pmon pebble services; } >/dev/null 2>&1
exit 0
