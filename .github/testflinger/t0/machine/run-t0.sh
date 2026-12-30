#!/bin/bash
# Machine side of the resolute t0 run, started detached by agent.sh; everything lands in ~/t0-out.
set -euo pipefail
T0=$(dirname "$(readlink -f "$0")")
CFG=$T0/../config
OUT=$HOME/t0-out S=/srv/share Q=/srv/queue
ARCH=$(dpkg --print-architecture)
export ARCH
export FIRMWARE_SHA256=698c5b3ace315a6df97f8e3300e98f2f8692395f0051c373c2b863c8c83fb701
CEOS=ghcr.io/canonical/sonic-ceos:4.32.5M-1
MGMT_IMAGE=sonicdev-microsoft.azurecr.io:443/docker-sonic-mgmt:latest
START=$(date +%s)
DISPATCH_STOP=$((START + 37800))
HARD_STOP=$((START + 41400))
mkdir -p "$OUT"
: > "$OUT/progress.log"
: > "$OUT/files.txt"
phase=start phase_start=$START phases="" testbeds=0 time_guard=false
progress() { echo "$(date -u +%FT%TZ) $*" | tee -a "$OUT/progress.log"; }
enter() {
    local now
    now=$(date +%s)
    if [ "$phase" != start ]; then
        phases="$phases $phase=$((now - phase_start))"
    fi
    phase=$1 phase_start=$now
    progress "phase $phase"
}
write_meta() {
    local rc=$1 failed=$2 pin refs=()
    for pin in "$CFG/$ARCH"/*.ref; do
        if [[ -f $pin ]]; then
            refs+=(--rawfile "$(basename "$pin" .ref)" "$pin")
        fi
    done
    MACHINE=$(hostname) MGMT=$(cat "$CFG/sonic-mgmt.ref") RC=$rc PHASE=$failed \
        PHASES="$phases" TESTBEDS=$testbeds TIME_GUARD=$time_guard \
        jq -Rs "${refs[@]}" '{
            machine: env.MACHINE, arch: env.ARCH, testbeds: (env.TESTBEDS | tonumber),
            tools: ($ARGS.named | map_values(trim)),
            artifact_id: (env.ARTIFACT_ID // ""), image_sha256: (env.IMAGE_SHA256 // ""),
            sonic_mgmt: env.MGMT, scope: (env.SCOPE // ""), files: [scan("\\S+")],
            phases: ([env.PHASES | scan("\\S+") | split("=") | {(.[0]): (.[1] | tonumber)}] | add // {}),
            time_guard: (env.TIME_GUARD == "true"), rc: (env.RC | tonumber), phase: env.PHASE
        }' "$OUT/files.txt"
}
finish() {
    local rc=$? failed=$phase
    set +e
    enter packing
    if [ -d $Q/results ]; then
        sudo tar -C $Q -cf - results | zstd -19 -T0 -q --force -o "$OUT/results.tar.zst"
    fi
    if command -v jq >/dev/null && write_meta "$rc" "$failed" > "$OUT/run-meta.json.tmp"; then
        mv "$OUT/run-meta.json.tmp" "$OUT/run-meta.json"
    else
        progress "could not write run-meta.json"
    fi
    progress "exit $rc"
    echo "$rc" > "$OUT/EXIT"
}
trap finish EXIT
if ! command -v jq >/dev/null; then
    progress "installing jq on the test host"
    sudo apt-get update -q
    sudo apt-get install -y -q jq
fi
target_arch=$(jq -er '.arch' "$CFG/target.json")
if [[ $target_arch != "$ARCH" ]]; then
    progress "Architecture mismatch: requested $target_arch, host $ARCH"
    exit 1
fi
progress "start arch=$ARCH scope=$SCOPE artifact=$REPO/$ARTIFACT_ID"

enter host-setup
bash "$T0/host-setup.sh" > "$OUT/host-setup.log" 2>&1
TESTBEDS=0 VCPU=0 POOL=default
eval "$(grep -E '^(TESTBEDS|VCPU|POOL)=[A-Za-z0-9_-]+$' "$OUT/host-setup.log")"
testbeds=$TESTBEDS
if [ "$SCOPE" = smoke ] && [ "$testbeds" -gt 2 ]; then testbeds=2; fi
progress "testbeds=$testbeds vcpu=$VCPU pool=$POOL"

enter payload
# GH_TOKEN is the workflow job's own token, read-only for actions and packages; it dies with that job.
zip=$(mktemp -d)/sonic-vs-img.zip
for _ in 1 2 3; do
    if ! url=$(curl -fsS -o /dev/null -w '%{redirect_url}' -H @<(printf 'Authorization: Bearer %s\n' "$GH_TOKEN") \
        "https://api.github.com/repos/$REPO/actions/artifacts/$ARTIFACT_ID/zip"); then
        url=""
    fi
    if [ -n "$url" ] && curl -fsSL -o "$zip" "$url"; then break; fi
    rm -f "$zip"
    sleep 30
done
echo "${ARTIFACT_DIGEST#sha256:}  $zip" | sha256sum -c -
mkdir "$S/disk"
IMAGE_SHA256=$(python3 -I "$T0/unpack.py" "$zip" "$S/disk/sonic-vs.img.gz" "$CFG/target.json")
rm -f "$zip"
rmdir "${zip%/*}"
export IMAGE_SHA256
gunzip "$S/disk/sonic-vs.img.gz"
if [[ $ARCH == arm64 ]]; then
    CEOS=$(cat "$CFG/arm64/ceos.ref")
    pkg=qemu-efi-aarch64_2026.05-2ubuntu3_all.deb
    mkdir "$S/firmware"
    curl -fsSL --retry 4 "https://archive.ubuntu.com/ubuntu/pool/main/e/edk2/$pkg" -o "$S/firmware/qemu-efi-aarch64.deb"
    echo "$FIRMWARE_SHA256  $S/firmware/qemu-efi-aarch64.deb" | sha256sum -c -
fi
bash "$T0/pull-images.sh" "$CFG/$ARCH" "$S" "$CEOS" "$MGMT_IMAGE"
unset GH_TOKEN
mkdir $S/sonic-mgmt
curl -fsSL --retry 5 "https://codeload.github.com/canonical/sonic-mgmt/tar.gz/$(cat "$CFG/sonic-mgmt.ref")" | tar -xz -C $S/sonic-mgmt --strip-components=1
openssl rand -hex 12 > $S/tb-pass
python3 -I "$T0/configure_sonic_mgmt.py" $S/sonic-mgmt tb "$(cat $S/tb-pass)" "$ARCH"
cp -a "$T0/../testbed" "$CFG" $S/
if [ -s "$CFG/issue-states.json" ]; then
    cp "$CFG/issue-states.json" "$OUT/"
    gw=$(sudo lxc network get lxdbr0 ipv4.address | cut -d/ -f1)
    setsid nohup python3 -I "$T0/issue_states.py" serve --states "$CFG/issue-states.json" --host "$gw" --port 8737 \
        > "$OUT/issue-proxy.log" 2>&1 < /dev/null &
    echo "http://$gw:8737" > $S/issue-proxy
fi

enter test-list
if [ "$SCOPE" = smoke ]; then
    cp "$CFG/smoke.txt" "$OUT/files.txt"
else
    # run_tests.sh silently drops files under its SKIP_FOLDERS.
    sudo docker run --rm -v $S/sonic-mgmt:/sm:ro -w /sm/.azure-pipelines/impacted_area_testing $MGMT_IMAGE \
        python3 get_test_scripts.py --features "" --location /sm/tests \
        | jq -er '.t0_checker[]' \
        | grep -vE '^(ptftests|acstests|saitests|scripts|k8s|sai_qualify)/' > "$OUT/files.txt"
fi
progress "$(wc -l < "$OUT/files.txt") test files"
mkdir $Q/{pending,claimed,done,finished,results}
chmod 1777 $Q/{pending,claimed,done,finished,results}
target=auto
if [ "$SCOPE" = smoke ]; then target=1; fi
python3 -I "$T0/make_chunks.py" "$OUT/files.txt" "$CFG/durations.json" $Q/pending $target 480 "$testbeds"

enter testbeds
for i in $(seq 1 "$testbeds"); do
    if [[ $ARCH == arm64 ]]; then
        sudo lxc init ubuntu:26.04 tb$i -p default -p t0arm
    else
        sudo lxc init ubuntu:26.04 tb$i --vm -s "$POOL" -c limits.cpu="$VCPU" -c limits.memory=18GiB -d root,size=140GiB
    fi
    sudo lxc config device add tb$i share disk source=$S path=$S readonly=true
    sudo lxc config device add tb$i queue disk source=$Q path=$Q
    sudo lxc start tb$i
done
for i in $(seq 1 "$testbeds"); do
    for _ in $(seq 120); do
        if sudo lxc exec tb$i -- true 2>/dev/null; then
            break
        fi
        sleep 5
    done
    if ! sudo lxc exec tb$i -- true 2>/dev/null; then
        echo "vm did not boot" > $Q/finished/tb$i
        progress "tb$i did not boot"
        continue
    fi
    (
        rc=0
        sudo lxc exec tb$i -- bash $S/testbed/tb-run.sh tb$i || rc=$?
        if [ ! -e $Q/finished/tb$i ]; then
            echo "lxc exec exited $rc before tb-run.sh finished" > $Q/finished/tb$i
            progress "tb$i exited without finishing (lxc exec rc=$rc)"
        fi
    ) > "$OUT/tb-$i.log" 2>&1 < /dev/null &
    # Many lxc exec calls at once fail with "transient scope not created".
    sleep 5
done

enter tests
while :; do
    now=$(date +%s)
    progress "chunks pending=$(ls $Q/pending | wc -l) running=$(ls $Q/claimed | wc -l) done=$(ls $Q/done | wc -l); testbeds finished=$(ls $Q/finished | wc -l)/$testbeds"
    if [ "$(ls $Q/finished | wc -l)" -ge "$testbeds" ]; then break; fi
    if [ "$now" -ge $DISPATCH_STOP ] && [ ! -e $Q/STOP ]; then
        touch $Q/STOP
        time_guard=true
        progress "time guard: no new chunks from now on"
    fi
    if [ "$now" -ge $HARD_STOP ]; then
        progress "hard stop: packing the results that exist"
        break
    fi
    sleep 300
done
if [ "$(ls $Q/done | wc -l)" -eq 0 ]; then
    progress "no chunk finished on any testbed"
    exit 3
fi
