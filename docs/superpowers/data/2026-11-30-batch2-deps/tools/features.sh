#!/bin/bash
# Turn on, on a SONiC switch, the features batch 2A/2B/2C containers only exercise when configured (NAT, sFlow, MACsec,
# an SNMP RO community, a VLAN with DHCP relay helpers, ndppd via proxy ARP), and persist them so the reload/cold/warm
# paths keep them; `restore` puts the saved config_db.json back.
# Usage (on the switch): sudo bash features.sh enable|restore   env: FEATURES (default "nat sflow macsec snmp"; 2C: "dhcp ndppd"),
#        MACSEC_PORT (default Ethernet8; empty = skip MACsec), DHCP_PORT (Vlan1000 member; default the last port that is no
#        PortChannel member, its routed IPs removed first), ROCKDEPS_CFGDB / ROCKDEPS_BAK (tests)
set -euo pipefail
cfgdb=${ROCKDEPS_CFGDB:-/etc/sonic/config_db.json}
bak=${ROCKDEPS_BAK:-$cfgdb.rockdeps-bak}
port=${MACSEC_PORT-Ethernet8}
case ${1:-} in
enable)
    [ -f $bak ] || cp $cfgdb $bak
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
    # dhcp_relay renders its relay agents and dhcpmon only for VLANs with DHCP helpers
    if has dhcp; then
        members=$(sonic-db-cli CONFIG_DB keys 'PORTCHANNEL_MEMBER|*' | awk -F'|' '{print $3}')
        dport=${DHCP_PORT:-$(sonic-db-cli CONFIG_DB keys 'PORT|*' | cut -d'|' -f2 | grep -vxF -f <(echo "$members"; echo __none__) | sort -V | tail -1)}
        config vlan add 1000
        if [ -n "$dport" ]; then
            for k in $(sonic-db-cli CONFIG_DB keys "INTERFACE|$dport|*"); do config interface ip remove "$dport" "${k##*|}"; done
            config vlan member add -u 1000 "$dport"; config interface startup "$dport"
        fi
        config interface ip add Vlan1000 192.168.200.1/24; config interface ip add Vlan1000 fc02:2000::1/64
        config vlan dhcp_relay add 1000 192.0.0.1
        # dhcp6relay reads DHCP_RELAY|Vlan1000 dhcpv6_servers (the `vlan dhcp_relay add` v6 form writes VLAN|..., which nothing renders)
        config dhcp_relay ipv6 destination add 1000 fc02:3000::1
    fi
    # swss runs ndppd only for VLANs with proxy ARP (needs the dhcp VLAN above)
    if has ndppd; then config vlan proxy_arp 1000 enabled; fi
    config save -y ;;
restore)
    [ -f $bak ] || { echo "no $bak" >&2; exit 1; }
    cp $bak $cfgdb && rm -f $bak
    config reload -y ;;
*) echo "usage: $0 enable|restore" >&2; exit 2 ;;
esac
