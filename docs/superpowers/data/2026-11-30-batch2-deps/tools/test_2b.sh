#!/bin/bash
# Checks the batch-2B tool changes: recipe-check/image-check --users, recipe lookup under platform/, 2B host commands.
# Usage: bash test_2b.sh   Needs: PyYAML, a sonic-buildimage checkout at ROCKDEPS_REPO (default ~/repos/sonic-buildimage).
set -u; here=$(cd "$(dirname "$0")" && pwd); repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}; fail=0
t() { local want=$1 d=$2; shift 2; "$@" >/tmp/t2b.out 2>&1; got=$?; [ $(( got != 0 )) = "$want" ] || { echo "FAIL $d (exit $got): $(tail -3 /tmp/t2b.out)"; fail=1; }; }
# 2A rocks no longer create any user: must pass with no --users
t 0 "teamd recipe passes without users" python3 "$here/recipe-check.py" "$repo/dockers/docker-teamd/rockcraft.yaml" --swss
# an old full-base recipe must fail
old=$(mktemp); git -C "$repo" show 26715f080:dockers/docker-sysmgr/rockcraft.yaml > "$old"
t 1 "sysmgr old recipe fails" python3 "$here/recipe-check.py" "$old"; rm -f "$old"
t 1 "socat extraction fails without --allow-socat" python3 "$here/recipe-check.py" "$repo/platform/broadcom/docker-syncd-brcm/rockcraft.yaml"
t 0 "socat extraction passes with --allow-socat" python3 "$here/recipe-check.py" "$repo/platform/broadcom/docker-syncd-brcm/rockcraft.yaml" --allow-socat
# a recipe that creates a user not listed in --users must fail; listed must pass
tmp=$(mktemp); sed 's|^      cp ${CRAFT_PROJECT_DIR}/manifest.json manifest.json$|&\n      groupadd -R ${CRAFT_PRIME} -g 110 Debian-snmp\n      useradd -R ${CRAFT_PRIME} -M -r -u 105 -g 110 Debian-snmp\n      rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock|' "$repo/dockers/docker-teamd/rockcraft.yaml" > "$tmp"
t 1 "unlisted user fails" python3 "$here/recipe-check.py" "$tmp" --swss
t 0 "listed user passes" python3 "$here/recipe-check.py" "$tmp" --swss --users Debian-snmp
t 1 "listed but missing user fails" python3 "$here/recipe-check.py" "$repo/dockers/docker-teamd/rockcraft.yaml" --swss --users _lldpd
rm -f "$tmp"
# recipe lookup finds platform/broadcom/docker-syncd-brcm
out=$(ROCKDEPS_DRYRUN=1 bash "$here/image-check.sh" docker-syncd-brcm 2>&1)
grep -q "recipe=$repo/platform/broadcom/docker-syncd-brcm" <<<"$out" || { echo "FAIL image-check recipe lookup: $out"; fail=1; }
# 2B host-side commands listed
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=sysmgr,lldp,snmp,syncd bash "$here/hostcmds.sh" 2>&1)
for w in "show lldp table" snmpget "bcmcmd"; do grep -q "$w" <<<"$out" || { echo "FAIL hostcmds lacks $w: $out"; fail=1; }; done
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=sysmgr,lldp,snmp,syncd bash "$here/mgmt-replay.sh" 2>&1)
for w in "lldpcli show chassis" snmpwalk "sai.profile"; do grep -q "$w" <<<"$out" || { echo "FAIL mgmt-replay lacks $w: $out"; fail=1; }; done
# run-paths passes the container list to the on-switch scripts, and has a mgmt path
out=$(ROCKDEPS_DRYRUN=1 ROCKDEPS_CTRS=lldp,snmp bash "$here/run-paths.sh" h /tmp/x hostcmds mgmt 2>&1)
grep -q "hostcmds: sudo ROCKDEPS_CTRS=lldp,snmp bash /var/tmp/hostcmds.sh" <<<"$out" || { echo "FAIL run-paths hostcmds ctrs: $out"; fail=1; }
grep -q "mgmt: sudo ROCKDEPS_CTRS=lldp,snmp bash /var/tmp/mgmt-replay.sh" <<<"$out" || { echo "FAIL run-paths mgmt: $out"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
