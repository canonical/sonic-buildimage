#!/bin/bash
# Plan Task 7-11 Step 5, run on the switch after swap.sh: services, host-side and sonic-mgmt commands, function checks,
# logs reaching the host. Usage (on switch): sudo bash validate.sh <container> | --save-pre <container>
# Needs: /var/tmp/{hostcmds,mgmt-replay}.sh.
# Prints PASS/FAIL lines and "RESULT: <n> FAIL"; exit 1 on any FAIL.
set -u
# state compared after a swss/bgp swap; `validate.sh --save-pre <ctr>` (deploy.sh, before the swap) keeps the first one
state() { echo "up=$(show interfaces status 2>/dev/null | grep -cw up) bgpnbr=$(show ip bgp summary 2>/dev/null | sed -n 's/^Total number of neighbors //p')"; }
if [ "${1:-}" = --save-pre ]; then case $2 in swss|bgp) [ -f /var/tmp/rockdeps-pre-$2.txt ] || state > /var/tmp/rockdeps-pre-$2.txt ;; esac; exit 0; fi
c=$1; fails=0
ok() { echo "PASS $*"; }; bad() { echo "FAIL $*"; fails=$((fails+1)); }
chk() { local d=$1; shift; if "$@" >/tmp/validate.out 2>&1; then ok "$d"; else bad "$d: $(tail -3 /tmp/validate.out | tr '\n' ' ')"; fi; }
for i in $(seq 30); do docker exec "$c" pebble services >/dev/null 2>&1 && break; sleep 5; done
sleep 30
# every service that start.sh starts must be active; dialout is started only when configured
st=$(docker exec "$c" pebble services 2>&1)
while read -r svc _ cur _; do
    # start, ledinit, enable_counters, chassis_db_init, delay, lm-sensors: oneshots; pcied exits 0 when pcie.yaml absent (S5232F); sharpd: frr test daemon
    case "$svc" in Service|start|ledinit|dialout|containercfgd|enable_counters|sharpd|chassis_db_init|delay|lm-sensors|pcied|"") continue ;; esac
    [ "$cur" = active ] && ok "service $svc active" || bad "service $svc is $cur"
done <<< "$st"
# host-side and sonic-mgmt commands (exit status of each docker exec is checked inside the scripts' -x log)
ROCKDEPS_CTRS=$c bash /var/tmp/hostcmds.sh > /tmp/validate-host.log 2>&1
tag="rockdeps-$c-$$"
chk "logger reaches host syslog" bash -c "docker exec -i $c bash -c 'echo $tag | logger -t rate-limit-test' && sleep 3 && grep -q '$tag' /var/log/syslog"
chk "sonic_py_common.logger reaches host syslog" bash -c "docker exec -i $c python3 -c 'from sonic_py_common import logger; logger.Logger(\"rockdeps\").log_notice(\"$tag-py\")' && sleep 3 && grep -q '$tag-py' /var/log/syslog"
chk "container_hardening mount|grep, ls" bash -c "docker exec $c bash -c 'mount | grep /etc/hosts' && docker exec $c bash -c 'ls /'"
chk "pidof rsyslogd" docker exec -i $c bash -c 'pidof rsyslogd'
chk "auto_techsupport sleep/kill" docker exec $c bash -c 'sleep 10 & kill -0 $!'
chk "ps aux (show services)" docker exec -i $c ps aux
chk "readiness probe" docker exec $c bash /usr/bin/readiness_probe.sh
# syslog rate limit per container (config/syslog.py): containercfgd must start and rewrite rsyslog.conf
ratelimit() {
    out=$(config syslog rate-limit-feature enable "$c" 2>&1); rc=$?
    # features the CLI does not offer (e.g. sysmgr) cannot be rate-limited at all: nothing to check through it
    grep -q "Invalid service name" <<<"$out" && { echo SKIP; return 0; }
    [ $rc = 0 ] || { echo "$out"; return 1; }
    # per-ASIC-only features (teamd, macsec) are not touched on a single-ASIC switch: nothing to check
    grep -q "Enabling syslog rate limit feature for $c" <<<"$out" || { echo SKIP; return 0; }
    # a later `enable` after `disable` only sees startup=enabled and skips (sonic-utilities quirk): start it ourselves
    grep -q "already enabled" <<<"$out" && docker exec "$c" pebble start containercfgd >/dev/null
    for i in $(seq 12); do docker exec "$c" pebble services containercfgd 2>/dev/null | grep -q " active " && break; sleep 5; done
    docker exec "$c" pebble services containercfgd | grep -q " active " || { docker exec "$c" pebble logs containercfgd -n 5; return 1; }
    config syslog rate-limit-container "$c" -i 345 -b 6789 >/dev/null || return 1
    for i in $(seq 12); do docker exec "$c" grep -q 6789 /etc/rsyslog.conf 2>/dev/null && break; sleep 5; done
    docker exec "$c" grep -q 6789 /etc/rsyslog.conf
}
if [ "$(ratelimit 2>/dev/null | tail -1)" = SKIP ]; then echo "SKIP syslog rate-limit: CLI does not act on $c here"
    chk "containercfgd imports, sonic-cfggen runs" bash -c "docker exec $c python3 -c 'import containercfgd.containercfgd' && docker exec $c sonic-cfggen -d -v DEVICE_METADATA.localhost.hostname"
else chk "syslog rate-limit via containercfgd" ratelimit; fi
config syslog rate-limit-container "$c" -i 0 -b 0 >/dev/null 2>&1; config syslog rate-limit-feature disable "$c" >/dev/null 2>&1
# `disable` fails on rocks (it docker-cp's its disable layer into the container's tmpfs /tmp, which pebble never
# sees) and leaves 099-containercfgd.yaml behind; containercfgd would then start on every container restart
# and restart rsyslogd during startup. Undo the enable by hand so later paths start clean.
docker exec "$c" pebble stop containercfgd >/dev/null 2>&1; docker exec "$c" rm -f /var/lib/pebble/default/layers/099-containercfgd.yaml 2>/dev/null
case $c in
gnmi)   chk "telemetry listening" bash -c "docker exec gnmi pgrep -f /usr/sbin/telemetry && ss -ltnp | grep -q telemetry" ;;
teamd)  chk "teamd processes" docker exec teamd pgrep -x teammgrd
        for pc in $(docker exec teamd ls /var/run/teamd 2>/dev/null | sed -n 's/\.sock$//p'); do chk "teamdctl $pc state" docker exec teamd teamdctl "$pc" state; done
        chk "show interfaces portchannel" show interfaces portchannel ;;
macsec) chk "macsecmgrd running" docker exec macsec pgrep -x macsecmgrd
        chk "wpa_supplicant/wpa_cli load" bash -c "docker exec macsec /usr/sbin/wpa_supplicant -v && docker exec macsec /usr/sbin/wpa_cli -v"
        chk "show macsec" show macsec ;;
nat)    chk "natmgrd/natsyncd running" bash -c "docker exec nat pgrep -x natmgrd && docker exec nat pgrep -x natsyncd"
        chk "iptables -t nat -L" docker exec nat iptables -t nat -L -n
        chk "conntrack -C" docker exec nat conntrack -C
        chk "show nat config" show nat config
        chk "restore_nat_entries imports" docker exec nat python3 -c "import swsscommon.swsscommon, sonic_py_common.logger" ;;
sflow)  chk "sflowmgrd/hsflowd running" bash -c "docker exec sflow pgrep -x sflowmgrd && docker exec sflow pgrep -x hsflowd"
        chk "port_index_mapper running" docker exec sflow pgrep -f port_index_mapper
        chk "sflowtool runs" bash -c "docker exec sflow /usr/bin/sflowtool -h 2>&1 | grep -qi usage"
        chk "show sflow" show sflow ;;
sysmgr) chk "rebootbackend running" docker exec sysmgr pgrep -x rebootbackend ;;
lldp)   chk "lldpd/lldpmgrd/lldp_syncd running" bash -c "docker exec lldp pgrep -x lldpd && docker exec lldp pgrep -f lldpmgrd && docker exec lldp pgrep -f lldp_syncd"
        chk "lldpd privsep child runs as _lldpd" bash -c "docker exec lldp ps -o user= -C lldpd | grep -qx _lldpd"
        chk "lldpcli show chassis" bash -c "docker exec lldp lldpcli show chassis | grep -q SysDescr"
        chk "show lldp table" show lldp table ;;
snmp)   comm=$(sonic-db-cli CONFIG_DB keys 'SNMP_COMMUNITY|*' 2>/dev/null | head -1 | cut -d'|' -f2); comm=${comm:-public}; snmpaddr=$(docker exec snmp cat /etc/snmp/snmpd.conf 2>/dev/null | sed -n 's/^agentAddress udp:\[\{0,1\}\([0-9.]*\)\]\{0,1\}:.*/\1/p' | head -1); snmpaddr=${snmpaddr:-127.0.0.1}
        chk "snmpd runs as Debian-snmp" bash -c "docker exec snmp ps -o user= -C snmpd | grep -qx Debian-snmp"
        chk "sonic_ax_impl running" docker exec snmp pgrep -f sonic_ax_impl
        chk "snmpget sysDescr (pass script)" bash -c "docker exec snmp snmpget -v2c -c $comm $snmpaddr 1.3.6.1.2.1.1.1.0 | grep -q SONiC"
        chk "snmpwalk ifDescr (agentx subagent)" bash -c "docker exec snmp snmpwalk -v2c -c $comm $snmpaddr 1.3.6.1.2.1.2.2.1.2 | grep -q STRING" ;;
syncd)  chk "syncd running" docker exec -i syncd bash -c 'ps aux | grep -v grep | grep -q /usr/bin/syncd'
        chk "bcmcmd ps" bash -c "bcmcmd ps | grep -qiE 'ena|link|up|down'"
        chk "saidump runs" bash -c "docker exec syncd saidump | head -1"
        chk "show interfaces status" show interfaces status
        chk "ledinit exited 0" bash -c "docker logs syncd 2>&1 | grep 'Service \"ledinit\" stopped' | tail -1 | grep -q 'code 0'"
        chk "switch object in ASIC_DB" bash -c "sonic-db-cli ASIC_DB keys 'ASIC_STATE:SAI_OBJECT_TYPE_SWITCH:*' | grep -q oid" ;;
swss)   chk "orchagent and the *mgrd/*syncd running" bash -c "for p in orchagent portsyncd neighsyncd vlanmgrd intfmgrd portmgrd buffermgrd vrfmgrd nbrmgrd coppmgrd fdbsyncd; do docker exec swss pgrep -x \$p >/dev/null || { echo \$p down; exit 1; }; done"
        chk "APPL_DB has routes" bash -c "sonic-db-cli APPL_DB keys 'ROUTE_TABLE:*' | grep -q ROUTE_TABLE"
        chk "show interfaces status" show interfaces status
        [ "$(sonic-db-cli CONFIG_DB hget 'VLAN_INTERFACE|Vlan1000' proxy_arp)" = enabled ] && chk "ndppd running (proxy ARP on)" docker exec swss pgrep -x ndppd
        chk "arp_update, enable_counters scripts present" docker exec swss bash -c 'test -x /usr/bin/arp_update && python3 -c "import swsscommon.swsscommon"' ;;
bgp)    chk "zebra/bgpd/staticd/fpmsyncd/bgpcfgd running" bash -c "for p in zebra bgpd staticd fpmsyncd; do docker exec bgp pgrep -x \$p >/dev/null || { echo \$p down; exit 1; }; done; docker exec bgp pgrep -f bgpcfgd"
        chk "frr daemons run as frr" bash -c "docker exec bgp ps -o user= -C zebra,bgpd | sort -u | grep -qx frr"
        chk "vtysh show version" bash -c "docker exec bgp vtysh -c 'show version' | grep -q FRRouting"
        chk "frr modules loaded (snmp, dplane_fpm_sonic)" bash -c "m=\$(docker exec bgp vtysh -c 'show modules'); grep -q dplane_fpm_sonic <<<\"\$m\" && grep -q snmp <<<\"\$m\""
        chk "show ip bgp summary" bash -c "show ip bgp summary | grep -q 'Total number of neighbors'"
        chk "TSA; TSB; TSC normal" bash -c "TSA >/dev/null 2>&1; TSB >/dev/null 2>&1; sleep 5; TSC 2>&1 | grep -qi normal"
        comm=$(sonic-db-cli CONFIG_DB keys 'SNMP_COMMUNITY|*' 2>/dev/null | head -1 | cut -d'|' -f2)
        # snmpd listens on its agentAddress only (dut2: mgmt/loopback IPs), as in the snmp checks
        snmpaddr=$(docker exec snmp cat /etc/snmp/snmpd.conf 2>/dev/null | sed -n 's/^agentAddress udp:\[\{0,1\}\([0-9.]*\)\]\{0,1\}:.*/\1/p' | head -1); snmpaddr=${snmpaddr:-127.0.0.1}
        [ -n "$comm" ] && chk "BGP4-MIB via frr agentx" bash -c "docker exec snmp snmpwalk -v2c -c $comm $snmpaddr 1.3.6.1.2.1.15.3.1.2 | grep -q INTEGER" ;;
dhcp_relay) chk "dhcprelayd running" docker exec dhcp_relay pgrep -f dhcprelayd
        if [ -n "$(sonic-db-cli CONFIG_DB hget 'VLAN|Vlan1000' 'dhcp_servers@')" ]; then
            chk "relay agent running (helper on Vlan1000)" bash -c "docker exec dhcp_relay pgrep -f 'dhcrelay|dhcp4relay'"
            chk "dhcpmon running" docker exec dhcp_relay pgrep -x dhcpmon
            chk "dhcp6relay running" docker exec dhcp_relay pgrep -x dhcp6relay
            chk "show dhcp_relay ipv4 helper" bash -c "show dhcp_relay ipv4 helper | grep -q 192.0.0.1"
        fi ;;
pmon)   chk "show platform summary" show platform summary
        chk "pmon shell and platform tools present" docker exec pmon sh -c 'command -v awk pip3 ipmitool dmidecode i2cget i2cset smartctl lspci lsblk sensors find mv sort stat rm'
        chk "pmon python imports" docker exec pmon python3 -c "import swsscommon.swsscommon, sonic_platform_base, sonic_py_common, psutil, blkinfo, libpci" ;;
esac
# swss/bgp: the dataplane and BGP view match what deploy.sh saved before the swap
pre=/var/tmp/rockdeps-pre-$c.txt
if [ -f "$pre" ]; then
    now=$(state)
    [ "$now" = "$(cat "$pre")" ] && ok "interfaces up / bgp neighbors as before the swap ($now)" || bad "interfaces/bgp changed: before '$(cat "$pre")' now '$now'"
fi
logs=$( (docker logs "$c" 2>&1; docker exec "$c" pebble logs -n 400 2>&1) )
log=$(grep -E "ImportError|ModuleNotFoundError|cannot open shared object file|undefined symbol|bad interpreter|exec format error|fork/exec [^:]*: no such file" <<<"$logs" | head -5)
[ -z "$log" ] && ok "no loader/import errors in logs" || bad "log errors: $log"
tb=$(grep -c Traceback <<<"$logs"); benign=$(grep -c "UndefinedError: 'GNMI' is undefined" <<<"$logs")
[ "$tb" -le "$benign" ] && ok "no unexpected Traceback ($tb, $benign benign)" || bad "$((tb-benign)) unexpected Traceback(s)"
grep -E "^\+ docker exec" /tmp/validate-host.log >/dev/null; err=$(grep -E "OCI runtime exec failed|executable file not found|No such file" /tmp/validate-host.log | head -3)
[ -z "$err" ] && ok "host-side commands" || bad "host-side commands: $err"
echo "RESULT: $fails FAIL"; exit $(( fails > 0 ))
