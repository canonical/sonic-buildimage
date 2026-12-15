#!/bin/bash
# Checks the batch-2C tool changes: 2C host/mgmt commands, features.sh dhcp/ndppd, ssh timeouts, --groups, reset-failed.
# Usage: bash test_2c.sh   Needs: PyYAML, a sonic-buildimage checkout at ROCKDEPS_REPO (default ~/repos/sonic-buildimage).
set -u; here=$(cd "$(dirname "$0")" && pwd); repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}; fail=0
t() { local want=$1 d=$2; shift 2; "$@" >/tmp/t2c.out 2>&1; got=$?; [ $(( got != 0 )) = "$want" ] || { echo "FAIL $d (exit $got): $(tail -3 /tmp/t2c.out)"; fail=1; }; }
has() { grep -qF -- "$2" <<<"$3" || { echo "FAIL $1 lacks '$2'"; fail=1; }; }
# 2C host-side and sonic-mgmt commands are listed
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=swss,bgp,dhcp_relay bash "$here/hostcmds.sh" 2>&1)
for w in "show interfaces status" "show ip bgp summary" "show runningconfiguration bgp" TSC "show dhcp_relay ipv4 helper" "swssloglevel -p"; do has hostcmds "$w" "$out"; done
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=swss,bgp,dhcp_relay bash "$here/mgmt-replay.sh" 2>&1)
for w in "redis-cli" "wc -l /proc/net/ipv6_route" "ss -nlp" "vtysh -c" "ps -fp"; do has mgmt-replay "$w" "$out"; done
# 2B defaults unchanged
out=$(ROCKDEPS_DRYRUN=1 bash "$here/hostcmds.sh" 2>&1); has "hostcmds default" "ctrs=database radv eventd mgmt-framework" "$out"
# features.sh: dhcp + ndppd issue the expected config commands; default FEATURES does not touch VLANs
stub=$(mktemp -d); log=$stub/log
for c in config sonic-db-cli show; do printf '#!/bin/bash\necho "%s $*" >> %s\n' "$c" "$log" > "$stub/$c"; chmod +x "$stub/$c"; done
printf '#!/bin/bash\necho "sonic-db-cli $*" >> %s\ncase "$*" in *"PORTCHANNEL_MEMBER"*) echo "PORTCHANNEL_MEMBER|PortChannel1|Ethernet0";; *"keys PORT|*"*) printf "PORT|Ethernet0\\nPORT|Ethernet4\\n";; esac\n' "$log" > "$stub/sonic-db-cli"
echo '{}' > "$stub/cfg.json"
PATH=$stub:$PATH ROCKDEPS_CFGDB=$stub/cfg.json ROCKDEPS_BAK=$stub/bak FEATURES="dhcp ndppd" bash "$here/features.sh" enable >/dev/null 2>&1
l=$(cat "$log")
for w in "config vlan add 1000" "config vlan member add -u 1000 Ethernet4" "config interface ip add Vlan1000 192.168.200.1/24" \
         "config interface ip add Vlan1000 fc02:2000::1/64" "config vlan dhcp_relay add 1000 192.0.0.1" \
         "config dhcp_relay ipv6 destination add 1000 fc02:3000::1" "config vlan proxy_arp 1000 enabled" "config save -y"; do has "features dhcp" "$w" "$l"; done
grep -q "Ethernet0" <<<"$(grep 'member add' <<<"$l")" && { echo "FAIL features picked a PortChannel member"; fail=1; }
[ -f "$stub/bak" ] || { echo "FAIL features did not back up config_db"; fail=1; }
: > "$log"; rm -f "$stub/bak"
PATH=$stub:$PATH ROCKDEPS_CFGDB=$stub/cfg.json ROCKDEPS_BAK=$stub/bak FEATURES="nat" bash "$here/features.sh" enable >/dev/null 2>&1
grep -q "vlan" "$log" && { echo "FAIL features nat touched VLANs"; fail=1; }
rm -rf "$stub"
# collect.sh ssh never hangs across a reboot
grep -q 'ConnectTimeout' "$here/collect.sh" && grep -q 'ServerAliveInterval' "$here/collect.sh" || { echo "FAIL collect.sh ssh has no timeouts"; fail=1; }
# run-paths restart clears systemd start limits first
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=swss,bgp bash "$here/run-paths.sh" h /tmp/x restart 2>&1)
has "run-paths restart" "systemctl reset-failed" "$out"; has "run-paths restart" "restart swss bgp" "$out"
# recipe-check --groups: frr + frrvty
tmp=$(mktemp); sed 's|^      cp ${CRAFT_PROJECT_DIR}/manifest.json manifest.json$|&\n      groupadd -R ${CRAFT_PRIME} -g 300 frr\n      groupadd -R ${CRAFT_PRIME} -g 299 frrvty\n      useradd -R ${CRAFT_PRIME} -M -r -u 300 -g 300 -G frrvty -d /nonexistent -s /usr/sbin/nologin frr\n      rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock|' "$repo/dockers/docker-teamd/rockcraft.yaml" > "$tmp"
t 0 "frr user + frr,frrvty groups pass" python3 "$here/recipe-check.py" "$tmp" --swss --users frr --groups frr,frrvty
t 1 "unlisted group frrvty fails" python3 "$here/recipe-check.py" "$tmp" --swss --users frr --groups frr
t 0 "teamd passes with no --groups" python3 "$here/recipe-check.py" "$repo/dockers/docker-teamd/rockcraft.yaml" --swss
rm -f "$tmp"
t 1 "orchagent recipe fails without --allow-dashapi" python3 "$here/recipe-check.py" "$repo/dockers/docker-orchagent/rockcraft.yaml" --team-filter
t 0 "orchagent recipe passes with --allow-dashapi" python3 "$here/recipe-check.py" "$repo/dockers/docker-orchagent/rockcraft.yaml" --team-filter --allow-dashapi
for f in hostcmds.sh mgmt-replay.sh features.sh validate.sh collect.sh image-check.sh run-paths.sh; do bash -n "$here/$f" || { echo "FAIL bash -n $f"; fail=1; }; done
[ $fail = 0 ] && echo PASS; exit $fail
