#!/bin/bash
# Plan 2A Task 7-11 / 2B Task 7 Step 4: local checks of a built chiselled rock image (target/<rock>.gz).
# Usage: image-check.sh <rock> [--swss] [--team-filter] [--users a,b] [--groups a,b]   Needs: docker, tar, readelf. Exit 1 on any FAIL.
# --users: service users etc/passwd must have beyond base-passwd's; --groups: same for etc/group (default: = --users);
# --allow-dashapi: docker-orchagent keeps libdashapi; env ROCKDEPS_DRYRUN=1 prints the recipe dir and exits.
set -uo pipefail
rock=$1; shift; swss=0; team=0; users=""; groups=-; dash=0
while [ $# -gt 0 ]; do case $1 in --swss) swss=1 ;; --team-filter) team=1 ;; --users) users=$2; shift ;; --groups) groups=$2; shift ;; --allow-dashapi) dash=1 ;; esac; shift; done
[ "$groups" = - ] && groups=$users
repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}
dir=$(ls -d "$repo/dockers/$rock" "$repo"/platform/*/"$rock" 2>/dev/null | head -1)
[ -n "${ROCKDEPS_DRYRUN:-}" ] && { echo "recipe=$dir"; exit 0; }
[ -f "$dir/rockcraft.yaml" ] || { echo "FAIL no recipe for $rock"; exit 1; }
fails=0; fail() { echo "FAIL $*"; fails=$((fails+1)); }
docker load -i "$repo/target/$rock.gz" >/dev/null
w=$(mktemp -d); trap 'rm -rf "$w"; docker rm -f rockcheck-$rock >/dev/null 2>&1' EXIT
docker create --name rockcheck-$rock "$rock:latest" >/dev/null && docker export rockcheck-$rock | tar -x -C "$w" 2>/dev/null
[ -f "$w/var/lib/chisel/manifest.wall" ] || fail "no var/lib/chisel/manifest.wall"
[ "$swss" = 1 ] && [ -e "$w/usr/bin/orchagent" ] && fail "usr/bin/orchagent present"
[ "$dash" = 0 ] && [ -e "$w/usr/lib/libdashapi.so" ] && fail "libdashapi.so present"
[ "$team" = 1 ] && { [ -e "$w/usr/bin/teamsyncd" ] || [ -e "$w/usr/bin/tlm_teamd" ]; } && fail "teamsyncd/tlm_teamd present"
# users beyond base-passwd's static set (uid < 100, nobody) must be exactly --users; no syslog, no hand-made _daemon_
extra=$(awk -F: '$3>=100 && $1!="nobody"{print $1}' "$w/etc/passwd" | sort | paste -sd, -)
[ "$extra" = "$(tr , '\n' <<<"$users" | sed '/^$/d' | sort | paste -sd, -)" ] || fail "etc/passwd service users '$extra' != '$users'"
gextra=$(awk -F: '$3>=100 && $1!="nogroup" && $1!="users"{print $1}' "$w/etc/group" | sort | paste -sd, -)
[ "$gextra" = "$(tr , '\n' <<<"$groups" | sed '/^$/d' | sort | paste -sd, -)" ] || fail "etc/group service groups '$gextra' != '$groups'"
# every file's owner and group exist in the image (catches a dropped user that still owns files)
ids=$(cut -d: -f3 "$w/etc/passwd" | paste -sd'|'); gids=$(cut -d: -f3 "$w/etc/group" | paste -sd'|')
# owners from the export stream itself (extracting as non-root would make every file the extractor's)
own=$(docker export rockcheck-$rock | tar -tv --numeric-owner -f - 2>/dev/null | awk '{split($2,o,"/"); print o[1], o[2], $6}' | grep -vE "^($ids) ($gids) ")
bad=$(head -3 <<<"$own"); [ -n "$bad" ] && fail "files owned by unknown uid/gid: $bad"
for u in $(tr , ' ' <<<"$users"); do id=$(awk -F: -v u="$u" '$1==u{print $3}' "$w/etc/passwd"); echo "INFO files owned by $u ($id): $(docker export rockcheck-$rock | tar -tv --numeric-owner -f - 2>/dev/null | awk -v i="$id" '{split($2,o,"/"); if (o[1]==i) print $6}' | paste -sd' ')"; done
# every ELF resolves its DT_NEEDED inside the image (ld.so search path + RUNPATH)
miss=$(find "$w" -xdev -type f \( -perm -u+x -o -name '*.so*' \) 2>/dev/null | while read -r f; do
    head -c4 "$f" 2>/dev/null | grep -q ELF || continue
    out=$(readelf -dW "$f" 2>/dev/null) || continue
    rel=${f#$w}; rp=$(sed -n 's/.*(R\(UN\)\?PATH).*\[\(.*\)\]/\2/p' <<<"$out" | tr ':' ' ' | sed "s#\$ORIGIN#$(dirname "$rel")#g")
    for lib in $(sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' <<<"$out"); do
        ok=0; for d in $rp /usr/lib/x86_64-linux-gnu /lib/x86_64-linux-gnu /usr/lib /lib /usr/local/lib; do [ -e "$w$d/$lib" ] && { ok=1; break; }; done
        [ $ok = 1 ] || echo "$lib <- $rel"
    done; done | grep -v '/usr/lib/x86_64-linux-gnu/systemd/' | sort -u)
[ -n "$miss" ] && fail "unresolved NEEDED: $(echo $miss | head -c 600)"
# paths other parts of SONiC expect: the manifest's CLI plugins (sonic-package-manager extracts them), containercfgd
# (`config syslog rate-limit-feature enable`) and sonic-cfggen it runs, and per-rock commands found in review
for f in $(python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print(' '.join(v for v in d.get('cli',{}).values() if isinstance(v,str) and v))" "$dir/manifest.json"); do
    [ -e "$w$f" ] || fail "manifest cli path $f missing"
done
if grep -q '"support-rate-limit": *true' "$dir/manifest.json"; then
    for f in /usr/bin/containercfgd /usr/local/bin/sonic-cfggen; do [ -e "$w$f" ] || [ -e "$w/usr/bin/${f##*/}" ] || fail "$f missing (support-rate-limit)"; done
fi
case $rock in
docker-sonic-gnmi) req="/usr/bin/nsenter" ;;        # telemetry runs host commands via nsenter (pkg/exec)
docker-macsec) req="/etc/wpa_supplicant.conf" ;;    # macsecmgrd: wpa_cli interface_add <port> /etc/wpa_supplicant.conf
docker-sflow) req="/usr/bin/awk" ;;                 # /etc/init.d/hsflowd pipes dmidecode/blkid into awk
# libsai: system("/sbin/insmod ..."), "ethtool -s", "tar -I lz4" (tar and system() run /bin/sh); bcmsh -> socat; saidump.sh -> redis-cli
docker-syncd-brcm) req="/bin/sh /sbin/insmod /usr/sbin/ethtool /usr/bin/lz4 /usr/bin/tar /usr/bin/socat /usr/bin/redis-cli /usr/bin/rdb-cli" ;;
docker-snmp) req="/usr/share/snmp/sysDescr_pass.py /etc/snmp/snmp.conf /var/lib/snmp" ;;  # snmpd.conf pass; libnetsnmp's `mibs :`
docker-lldp) req="/etc/lldpd.d" ;;                  # waitfor_lldp_ready.sh: lldpcli -c /etc/lldpd.d
# arp_update: arping/ndisc6/timeout/xargs; ndppd service; vxlanmgrd /sbin/brctl, vlanmgrd /sbin/bridge; swssconfig.sh mv/mktemp
docker-orchagent) req="/usr/bin/awk /usr/bin/ping6 /usr/sbin/arping /usr/bin/ndisc6 /usr/sbin/ndppd /sbin/brctl /sbin/bridge /usr/bin/timeout /usr/bin/xargs /usr/bin/mv /usr/bin/mktemp" ;;
# sonic-mgmt: ss -nlp | grep, ps | sed
docker-dhcp-relay) req="/usr/bin/ss /usr/bin/sed" ;;
# zebra -M dplane_fpm_sonic -M snmp, bgpd -M snmp [-M bmp]; vtysh reads /etc/pam.d/frr
docker-fpm-frr) req="/usr/bin/awk /usr/lib/x86_64-linux-gnu/frr/modules/dplane_fpm_sonic.so /usr/lib/x86_64-linux-gnu/frr/modules/zebra_snmp.so /usr/lib/x86_64-linux-gnu/frr/modules/bgpd_snmp.so /usr/lib/x86_64-linux-gnu/frr/modules/bgpd_bmp.so /etc/pam.d/frr /etc/snmp/frr.conf" ;;
# start.sh: pip3/awk; pmon-dev-bridge: sh/mknod; S5232F: ipmitool/dmidecode/i2cget/i2cset/sensors; stormond: smartctl/lsblk/iSmart/SmartCmd; pcied: lspci
docker-platform-monitor) req="/bin/sh /usr/bin/awk /usr/bin/mknod /usr/bin/pip3 /usr/bin/ipmitool /usr/sbin/dmidecode /usr/sbin/i2cget /usr/sbin/i2cset /usr/bin/sensors /usr/sbin/smartctl /usr/bin/lsblk /usr/bin/lspci /usr/bin/iSmart /usr/bin/SmartCmd /usr/share/stormond" ;;
*) req="" ;;
esac
for f in $req; do [ -e "$w$f" ] || [ -L "$w$f" ] || fail "$f missing"; done
# every script SONiC ships (usr/bin, usr/sbin, etc/init.d) has its shebang interpreter, and env's target, in the image
for f in "$w"/usr/bin/* "$w"/usr/sbin/* "$w"/etc/init.d/*; do
    [ -f "$f" ] && [ -x "$f" ] || continue
    # yang2dsdl: libyang3 helper nobody runs; bgp_eoiu_marker.py: swss script for the bgp container (#!/usr/bin/env python,
    # unresolvable in the Dockerfile images too)
    case ${f#$w} in /usr/bin/yang2dsdl|/usr/bin/bgp_eoiu_marker.py) continue ;; esac
    read -r first < "$f" 2>/dev/null || continue
    [[ "$first" == '#!'* ]] || continue
    set -- ${first#\#!}; interp=${1:-}; [ "$interp" = /usr/bin/env ] && { [ -e "$w$interp" ] || fail "${f#$w}: shebang $interp missing"; interp=/usr/bin/${2:-}; }
    [ -e "$w$interp" ] || [ -e "$w/usr$interp" ] || fail "${f#$w}: interpreter $interp missing"
done
# each pebble service binary starts far enough to print something (no loader error)
for exe in $(sed -n 's/^ *command: *\([^ ]*\).*/\1/p' "$dir/rockcraft.yaml" | sort -u); do
    case $exe in /*) ;; *) for d in /usr/bin /usr/sbin; do [ -e "$w$d/$exe" ] && { exe=$d/$exe; break; }; done ;; esac
    [ -e "$w$exe" ] || { fail "service binary $exe missing"; continue; }
    head -c4 "$w$exe" | grep -q ELF || continue
    out=$(timeout 10 docker run --rm --entrypoint "$exe" "$rock:latest" --help 2>&1 | head -5)
    grep -qiE "cannot open shared object|not found|error while loading" <<<"$out" && fail "$exe: $out"
done
echo "SIZE $(du -sh "$w" | cut -f1) rootfs, $(docker image inspect -f '{{.Size}}' "$rock:latest") bytes image"
[ $fails = 0 ] && echo PASS || echo "$fails FAIL"; exit $(( fails > 0 ))
