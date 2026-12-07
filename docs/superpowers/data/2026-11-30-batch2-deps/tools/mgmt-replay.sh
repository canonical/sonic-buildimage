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
exit 0
