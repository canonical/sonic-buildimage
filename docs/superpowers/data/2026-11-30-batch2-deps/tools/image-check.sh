#!/bin/bash
# Plan Task 7-11 Step 4: local checks of a built 2A rock image (target/<rock>.gz).
# Usage: image-check.sh <rock> [--swss] [--team-filter]   Needs: docker, tar, readelf. Exit 1 on any FAIL.
set -uo pipefail
rock=$1; shift; swss=0; team=0
for a in "$@"; do [ "$a" = --swss ] && swss=1; [ "$a" = --team-filter ] && team=1; done
repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}
fails=0; fail() { echo "FAIL $*"; fails=$((fails+1)); }
docker load -i "$repo/target/$rock.gz" >/dev/null
w=$(mktemp -d); trap 'rm -rf "$w"; docker rm -f rockcheck-$rock >/dev/null 2>&1' EXIT
docker create --name rockcheck-$rock "$rock:latest" >/dev/null && docker export rockcheck-$rock | tar -x -C "$w" 2>/dev/null
[ -f "$w/var/lib/chisel/manifest.wall" ] || fail "no var/lib/chisel/manifest.wall"
[ "$swss" = 1 ] && [ -e "$w/usr/bin/orchagent" ] && fail "usr/bin/orchagent present"
[ -e "$w/usr/lib/libdashapi.so" ] && fail "libdashapi.so present"
[ "$team" = 1 ] && { [ -e "$w/usr/bin/teamsyncd" ] || [ -e "$w/usr/bin/tlm_teamd" ]; } && fail "teamsyncd/tlm_teamd present"
grep -qE '^_daemon_:[^:]*:584792:584792:' "$w/etc/passwd" || fail "_daemon_ missing from etc/passwd"
grep -q '^syslog:' "$w/etc/passwd" && fail "syslog user present"
bad=$(find "$w" -xdev \( -uid 999 -o -gid 1001 \) 2>/dev/null | head -3); [ -n "$bad" ] && fail "files owned by 999/1001: $bad"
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
for f in $(python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print(' '.join(v for v in d.get('cli',{}).values() if isinstance(v,str) and v))" "$repo/dockers/$rock/manifest.json"); do
    [ -e "$w$f" ] || fail "manifest cli path $f missing"
done
if grep -q '"support-rate-limit": *true' "$repo/dockers/$rock/manifest.json"; then
    for f in /usr/bin/containercfgd /usr/local/bin/sonic-cfggen; do [ -e "$w$f" ] || [ -e "$w/usr/bin/${f##*/}" ] || fail "$f missing (support-rate-limit)"; done
fi
case $rock in
docker-sonic-gnmi) req="/usr/bin/nsenter" ;;        # telemetry runs host commands via nsenter (pkg/exec)
docker-macsec) req="/etc/wpa_supplicant.conf" ;;    # macsecmgrd: wpa_cli interface_add <port> /etc/wpa_supplicant.conf
docker-sflow) req="/usr/bin/awk" ;;                 # /etc/init.d/hsflowd pipes dmidecode/blkid into awk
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
for exe in $(sed -n 's/^ *command: *\([^ ]*\).*/\1/p' "$repo/dockers/$rock/rockcraft.yaml" | sort -u); do
    [ -e "$w$exe" ] || { fail "service binary $exe missing"; continue; }
    head -c4 "$w$exe" | grep -q ELF || continue
    out=$(timeout 10 docker run --rm --entrypoint "$exe" "$rock:latest" --help 2>&1 | head -5)
    grep -qiE "cannot open shared object|not found|error while loading" <<<"$out" && fail "$exe: $out"
done
echo "SIZE $(du -sh "$w" | cut -f1) rootfs, $(docker image inspect -f '{{.Size}}' "$rock:latest") bytes image"
[ $fails = 0 ] && echo PASS || echo "$fails FAIL"; exit $(( fails > 0 ))
