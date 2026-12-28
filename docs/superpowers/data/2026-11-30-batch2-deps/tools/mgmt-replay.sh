#!/bin/bash
# Trigger for collect.sh: replay, on the switch, the commands sonic-mgmt tests run inside the batch 2A/2B containers
# (docs/superpowers/data/2026-11-30-batch2-deps/sonic-mgmt-execs.tsv and design 4.4). Only read-only / harmless ones.
# Usage (on the switch): sudo [ROCKDEPS_CTRS=a,b] bash mgmt-replay.sh  (ROCKDEPS_DRYRUN=1 prints the list)   Needs: those containers running.
IFS=, read -r -a ctrs <<< "${ROCKDEPS_CTRS:-gnmi,teamd,macsec,nat,sflow}"
if [ -n "${ROCKDEPS_DRYRUN:-}" ]; then echo "ctrs=${ctrs[*]}"; grep -E "^ *(docker|has)" "$0"; exit 0; fi
has() { [[ " ${ctrs[*]} " == *" $1 "* ]]; }
set -x
for c in "${ctrs[@]}"; do
    # container_hardening, syslog rate limit, auto_techsupport
    docker exec "$c" bash -c 'mount | grep /etc/hosts' >/dev/null
    docker exec "$c" bash -c 'ls /dev/sda /dev/vda /dev/nvme0n1' >/dev/null 2>&1
    docker exec -i "$c" bash -c 'pidof rsyslogd' >/dev/null
    docker exec -i "$c" bash -c 'echo test | logger -t rate-limit-test'
    docker exec -i "$c" bash -c 'python3 -c "from sonic_py_common import logger; logger.Logger(\"rockdeps\").log_notice(\"rockdeps\")"'
    docker exec "$c" bash -c 'sleep 1 & kill -0 $!; test -d /tmp && [ -d /tmp ]; cat /etc/hostname; ps aux; pgrep -x pebble' >/dev/null
    docker exec "$c" bash -c 'cp /etc/hostname /tmp/rd && touch /tmp/rd && tail -1 /tmp/rd && chmod 644 /tmp/rd && rm -f /tmp/rd' >/dev/null
    docker exec "$c" bash -c 'command -v pkill grep sed cut echo' >/dev/null
done
if has lldp; then
    docker exec -i lldp bash -c 'lldpcli show chassis | grep "SysDescr:" | sed -e "s/^\s*SysDescr:\s*//g"' >/dev/null
    docker exec lldp lldpctl -f keyvalue >/dev/null; docker exec lldp cat /etc/lldpd.conf >/dev/null
fi
if has snmp; then
    comm=$(sonic-db-cli CONFIG_DB keys 'SNMP_COMMUNITY|*' 2>/dev/null | head -1 | cut -d'|' -f2); comm=${comm:-public}
    snmpaddr=$(docker exec snmp cat /etc/snmp/snmpd.conf 2>/dev/null | sed -n 's/^agentAddress udp:\[\{0,1\}\([0-9.]*\)\]\{0,1\}:.*/\1/p' | head -1); snmpaddr=${snmpaddr:-127.0.0.1}
    docker exec snmp snmpget -v 2c -c "$comm" "$snmpaddr" 1.3.6.1.2.1.25.2.3.1.6.1 >/dev/null 2>&1
    docker exec snmp snmpwalk -v 2c -c "$comm" "$snmpaddr" 1.3.6.1.2.1.1 >/dev/null
    docker exec snmp grep sysContact /etc/snmp/snmpd.conf >/dev/null; docker exec snmp cat /etc/snmp/snmpd.conf >/dev/null
    docker exec snmp pgrep -f sonic_ax_impl >/dev/null
fi
if has syncd; then
    docker exec -i syncd bash -c 'ps aux | grep /usr/bin/syncd' >/dev/null
    docker exec syncd bash -c 'cat /etc/sai.d/sai.profile | grep SAI_INIT_CONFIG_FILE; ls /tmp/sai.profile; cat /usr/share/sonic/hwsku/sai.profile' >/dev/null 2>&1
    docker exec syncd ip -j macsec show >/dev/null 2>&1; docker exec syncd bash -c 'echo x | wc -l; command -v sync chmod rm' >/dev/null
    docker exec syncd saidump >/dev/null 2>&1
fi
has teamd && for pc in $(docker exec teamd ls /var/run/teamd 2>/dev/null | sed -n 's/\.sock$//p'); do
    docker exec teamd teamdctl "$pc" state >/dev/null
done
has sflow && docker exec sflow bash -c 'grep -c . /etc/hsflowd.conf; cut -d" " -f1 /etc/hostname; pgrep hsflowd; test -x /usr/bin/sflowtool' >/dev/null 2>&1
has sflow && docker exec sflow sh -c 'echo ok' >/dev/null
# batch 2C (sonic-mgmt-execs.tsv): swssconfig/arping/pkill/kill change state, so only their presence is checked
if has swss; then
    docker exec swss redis-cli -n 0 keys 'PORT_TABLE:*' >/dev/null; docker exec -i swss ping -c 1 127.0.0.1 >/dev/null
    docker exec swss bash -c 'time wc -l /proc/net/ipv6_route' >/dev/null 2>&1; docker exec swss cat /etc/hostname >/dev/null
    docker exec swss sh -c 'command -v swssconfig arping pkill kill rm cp echo countersyncd orchagent_restart_check' >/dev/null
    docker exec swss bash -c 'grep -c . /usr/bin/arp_update; pgrep -x pebble; pidof rsyslogd; ps aux; true' >/dev/null
fi
if has bgp; then
    docker exec bgp vtysh -c 'show bgp summary' >/dev/null; docker exec bgp vtysh -c 'show running-config' >/dev/null
    docker exec bgp bash -c "ls /var/log/frr; grep -c . /etc/frr/frr.conf | tail -1" >/dev/null 2>&1
    docker exec bgp bash -c 'command -v cp touch chmod rm pkill pgrep tail cat grep; test -x /usr/lib/frr/ospfd && test -x /usr/lib/frr/bfdd' >/dev/null
fi
if has dhcp_relay; then
    docker exec -t dhcp_relay ss -nlp >/dev/null; docker exec dhcp_relay bash -c 'ss -nlp | grep dhcp' >/dev/null 2>&1
    docker exec dhcp_relay pgrep -af dhcrelay >/dev/null 2>&1; docker exec dhcp_relay ps -fp 1 | sed "1d" >/dev/null
    docker exec dhcp_relay bash -c 'true; pebble services | grep dhcp' >/dev/null 2>&1
fi
# batch 2D (sonic-mgmt-execs.tsv): pmon tests run find/stat/mv/sort/rm/pgrep/ps/grep/ls/python3
if has pmon; then
    docker exec pmon bash -c 'find /tmp -maxdepth 1; stat /etc/hostname; ps aux; pgrep -f pebble | sort' >/dev/null 2>&1
    docker exec pmon bash -c 'cp /etc/hostname /tmp/rd-pmon && mv /tmp/rd-pmon /tmp/rd-pmon2 && rm -f /tmp/rd-pmon2' >/dev/null
    docker exec pmon bash -c 'ls /etc/sensors.d 2>/dev/null; command -v find mv sort stat rm grep kill ps pgrep' >/dev/null 2>&1
    docker exec pmon python3 -c 'import sonic_platform_base' >/dev/null
fi
exit 0
