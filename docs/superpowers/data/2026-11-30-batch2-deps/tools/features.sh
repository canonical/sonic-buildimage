#!/bin/bash
# Turn on, on a SONiC switch, the features batch 2A containers only exercise when configured (NAT, sFlow, MACsec),
# and persist them so the reload/cold/warm paths keep them; `restore` puts the saved config_db.json back.
# Usage (on the switch): sudo bash features.sh enable|restore   env: MACSEC_PORT (default Ethernet8; empty = skip MACsec)
set -euo pipefail
bak=/etc/sonic/config_db.json.rockdeps-bak
port=${MACSEC_PORT-Ethernet8}
case ${1:-} in
enable)
    [ -f $bak ] || cp /etc/sonic/config_db.json $bak
    config nat feature enable
    config sflow enable
    config sflow interface enable all
    if [ -n "$port" ]; then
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
