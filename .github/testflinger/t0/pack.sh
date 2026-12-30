#!/bin/bash
# Pack agent/, machine/, testbed/ and config/ into the Testflinger attachment, with the known-failures.yaml and
# sonic-mgmt.ref of the commit under test (known-failures.yaml is also left in the working directory for the verdict)
# and chunk durations overridden by the newest earlier run that measured any.
# It also snapshots the GitHub issues the sonic-mgmt mark conditions name into config/; sonic-mgmt asks GitHub for any it lacks.
# usage: pack.sh <tarball>, with CTX from resolve.sh.
set -euo pipefail
T0=$(dirname "$(readlink -f "$0")")
tarball=$1
ref=$(jq -r .ref <<< "$CTX")
arch=$(jq -r .arch <<< "$CTX")
if [[ $arch != arm64 && $arch != amd64 ]]; then
    echo "invalid t0 architecture: $arch" >&2
    exit 1
fi
rm -rf pack
mkdir pack
cp -a "$T0/agent" "$T0/machine" "$T0/testbed" "$T0/config" pack/
if [[ $arch == arm64 ]]; then
    cp "$T0/../../arm64-vs/firmware.ref" pack/config/
fi
jq -c '{arch,sha,event}' <<< "$CTX" > pack/config/target.json
find pack -name __pycache__ -type d -prune -exec rm -rf {} +

if ! mgmt=$(gh api "repos/$REPO/contents/.github/testflinger/t0/config/sonic-mgmt.ref?ref=$ref" --jq '.content | @base64d' 2>/dev/null); then
    mgmt=$(cat "$T0/config/sonic-mgmt.ref")
fi
if [[ ! "$mgmt" =~ ^[0-9a-f]{40}$ ]]; then
    echo "invalid sonic-mgmt.ref: $mgmt" >&2
    exit 1
fi
if ! status=$(gh api "repos/canonical/sonic-mgmt/compare/202605_resolute...$mgmt" --jq .status 2>/dev/null); then
    status="not found"
fi
if [[ "$status" != identical && "$status" != behind ]]; then
    echo "sonic-mgmt.ref $mgmt not on canonical/sonic-mgmt:202605_resolute ($status)" >&2
    exit 1
fi
printf '%s\n' "$mgmt" > pack/config/sonic-mgmt.ref

snapshot_issues() {
    local mgmt d f
    mgmt=$(cat pack/config/sonic-mgmt.ref) d=tests/common/plugins/conditional_mark
    rm -rf conds
    mkdir conds
    for f in $(gh api "repos/canonical/sonic-mgmt/contents/$d?ref=$mgmt" --jq '.[].name | select(test("^tests_mark_conditions.*[.]yaml$"))'); do
        gh api -H 'Accept: application/vnd.github.raw' "repos/canonical/sonic-mgmt/contents/$d/$f?ref=$mgmt" > "conds/$f"
    done
    python3 -I "$T0/issue_states.py" snapshot --out pack/config/issue-states.json conds/*.yaml
}
if ! snapshot_issues; then
    echo "::warning::the issue snapshot is incomplete; sonic-mgmt asks GitHub itself for the missing issues"
fi
cp "$T0/issue_states.py" pack/machine/

if kf=$(gh api "repos/$REPO/contents/.github/testflinger/t0/config/known-failures.yaml?ref=$ref" --jq .content 2>/dev/null); then
    base64 -d <<< "$kf" > known-failures.yaml
else
    cp "$T0/config/known-failures.yaml" known-failures.yaml
fi
# The testbeds pick the files to rerun with the same list.
cp known-failures.yaml pack/config/
cp "$T0/verdict.py" pack/testbed/

pattern='resolute-t0-????????????-[0-9]*'
if [[ $arch == arm64 ]]; then pattern='resolute-t0-arm64-????????????-[0-9]*'; fi
for id in $(gh run list -R "$REPO" -w resolute-t0.yml -s completed -L 10 --json databaseId --jq '.[].databaseId'); do
    rm -rf prev
    if ! gh run download "$id" -R "$REPO" -p "$pattern" -D prev 2>/dev/null; then
        continue
    fi
    measured=$(find prev -name durations.json -size +2c -print -quit)
    if [ -z "$measured" ]; then
        continue
    fi
    jq -s '.[0] + .[1]' pack/config/durations.json "$measured" > pack/config/durations.json.tmp
    mv pack/config/durations.json.tmp pack/config/durations.json
    echo "durations from run $id over the committed ones"
    break
done
rm -rf prev
tar -czf "$tarball" -C pack .
