#!/bin/bash
# Turn on, on a SONiC switch, the features batch 2A/2B containers only exercise when configured (NAT, sFlow, MACsec,
# an SNMP RO community), and persist them so the reload/cold/warm paths keep them; `restore` puts the saved config_db.json back.
# Usage (on the switch): sudo bash features.sh enable|restore   env: MACSEC_PORT (default Ethernet8; empty = skip MACsec),
#        FEATURES (default "nat sflow macsec snmp")
set -euo pipefail
bak=/etc/sonic/config_db.json.rockdeps-bak
port=${MACSEC_PORT-Ethernet8}
case ${1:-} in
enable)
    [ -f $bak ] || cp /etc/sonic/config_db.json $bak
    has() { [[ " ${FEATURES:-nat sflow macsec snmp} " == *" $1 "* ]]; }
    if has nat; then config nat feature enable; fi
    if has sflow; then config sflow enable; config sflow interface enable all; fi
    # snmpd only answers (and runs its pass script / AgentX paths) for a configured community
    if has snmp && [ -z "$(sonic-db-cli CONFIG_DB keys 'SNMP_COMMUNITY|*')" ]; then config snmp community add public RO; fi
    if has macsec && [ -n "$port" ]; then
        k=$(printf '%064d' 1)
        config macsec profile add rockdeps --primary_cak $k --primary_ckn $k 2>/dev/null || true
        config macsec port add "$port" rockdeps 2>/dev/null || true
        config interface startup "$port"
    fi
    config save -y ;;
restore)
    [ -f $bak ] || { echo "no $bak" >&2; exit 1; }
    cp $bak /etc/sonic/config_db.json && rm -f $bak
    config reload -y ;;
*) echo "usage: $0 enable|restore" >&2; exit 2 ;;
esac
