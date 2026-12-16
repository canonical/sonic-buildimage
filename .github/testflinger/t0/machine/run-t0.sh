#!/bin/bash
# Machine side of the resolute t0 run, started detached by agent.sh; everything lands in ~/t0-out.
set -euo pipefail
T0=$(dirname "$(readlink -f "$0")")
CFG=$T0/../config
OUT=$HOME/t0-out S=/srv/share Q=/srv/queue
ARCH=${ARCH:-$(dpkg --print-architecture)}
MGMT_IMAGE=sonicdev-microsoft.azurecr.io:443/docker-sonic-mgmt:latest
PTF_IMAGE=sonicdev-microsoft.azurecr.io:443/docker-ptf:202605
PTF_LATEST=sonicdev-microsoft.azurecr.io:443/docker-ptf:latest
if [ "$ARCH" = arm64 ]; then
    CEOS=ghcr.io/canonical/sonic-ceos:4.34.9.2M-arm64
    CEOS_VER=4.34.9.2M
    CEOS_TAG=ceosimage:${CEOS_VER}-1
    AAVMF_URL=http://archive.ubuntu.com/ubuntu/pool/main/e/edk2/qemu-efi-aarch64_2026.05-2ubuntu3_all.deb
    AAVMF_SHA256=698c5b3ace315a6df97f8e3300e98f2f8692395f0051c373c2b863c8c83fb701
    ONIE_ISO_URL=https://packages.trafficmanager.net/public/onie/onie-recovery-arm64-qemu_armv8a-r0.iso
    ONIE_ISO_SHA256=ffcf0a59f2a8c78797534239f493c0bc85e2a7f12690c5db1ee676dab872cb4b
else
    CEOS=ghcr.io/canonical/sonic-ceos:4.32.5M-1
    CEOS_VER=4.32.5M
    CEOS_TAG=ceosimage:${CEOS_VER}-1
fi
START=$(date +%s)
DISPATCH_STOP=$((START + 37800))
HARD_STOP=$((START + 41400))
mkdir -p "$OUT"
: > "$OUT/progress.log"
phase=start phase_start=$START phases="" testbeds=0 time_guard=false MASK_PID=""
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
finish() {
    local rc=$? failed=$phase
    set +e
    if [ -n "$MASK_PID" ]; then
        kill "$MASK_PID" 2>/dev/null || true
    fi
    enter packing
    if [ -d $Q/results ]; then
        sudo tar -C $Q -cf - results | zstd -19 -T0 -q --force -o "$OUT/results.tar.zst"
    fi
    RC=$rc PHASE=$failed PHASES="$phases" TESTBEDS=$testbeds TIME_GUARD=$time_guard MGMT=$(cat "$CFG/sonic-mgmt.ref") ARCH=$ARCH \
        python3 - "$OUT/files.txt" "$OUT/run-meta.json" <<'EOF'
import json, os, socket, sys
from pathlib import Path
files = Path(sys.argv[1]).read_text().split() if Path(sys.argv[1]).exists() else []
Path(sys.argv[2]).write_text(json.dumps({
    "machine": socket.gethostname(), "arch": os.environ.get("ARCH", "amd64"), "testbeds": int(os.environ["TESTBEDS"]),
    "artifact_id": os.environ.get("ARTIFACT_ID", ""), "image_sha256": os.environ.get("IMAGE_SHA256", ""),
    "sonic_mgmt": os.environ["MGMT"], "scope": os.environ.get("SCOPE", ""), "files": files,
    "phases": {k: int(v) for k, v in (p.split("=") for p in os.environ["PHASES"].split())},
    "time_guard": os.environ["TIME_GUARD"] == "true", "rc": int(os.environ["RC"]), "phase": os.environ["PHASE"]},
    indent=1))
EOF
    progress "exit $rc"
    echo "$rc" > "$OUT/EXIT"
}
trap finish EXIT
progress "start arch=$ARCH scope=$SCOPE artifact=$REPO/$ARTIFACT_ID"

enter host-setup
ARCH=$ARCH bash "$T0/host-setup.sh" > "$OUT/host-setup.log" 2>&1
TESTBEDS=0 VCPU=0 POOL=default
eval "$(grep -E '^(TESTBEDS|VCPU|POOL)=[A-Za-z0-9_-]+$' "$OUT/host-setup.log")"
testbeds=$TESTBEDS
if [ "$SCOPE" = smoke ] && [ "$testbeds" -gt 2 ]; then testbeds=2; fi
progress "testbeds=$testbeds vcpu=$VCPU pool=$POOL"

enter payload
# GH_TOKEN is the workflow job's own token, read-only for actions and packages; it dies with that job.
zip=$S/sonic-vs-img.zip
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
python3 -m zipfile -e "$zip" $S
rm -f "$zip"
dc=$(mktemp -d -p /dev/shm)
printf '%s' "$GH_TOKEN" | sudo env DOCKER_CONFIG="$dc" docker login ghcr.io -u token --password-stdin >/dev/null
sudo env DOCKER_CONFIG="$dc" docker pull -q "$CEOS"
if [ "$ARCH" = arm64 ]; then
    repo_lc=${REPO,,}
    mgmt_ref=ghcr.io/$repo_lc/docker-sonic-mgmt:$MGMT_TAG
    ptf_ref=ghcr.io/$repo_lc/docker-ptf:$PTF_TAG
    sudo env DOCKER_CONFIG="$dc" docker pull -q "$mgmt_ref"
    sudo env DOCKER_CONFIG="$dc" docker pull -q "$ptf_ref"
fi
sudo rm -rf "$dc"
unset GH_TOKEN
sudo docker tag "$CEOS" "$CEOS_TAG"
sudo docker save "$CEOS_TAG" -o $S/ceos.tar
if [ "$ARCH" = arm64 ]; then
    IMAGE_SHA256=$(sha256sum $S/sonic-vs.bin | cut -d' ' -f1)
    export IMAGE_SHA256
    sudo docker tag "$mgmt_ref" "$MGMT_IMAGE"
    sudo docker save "$MGMT_IMAGE" -o $S/docker-sonic-mgmt.tar
    sudo docker tag "$ptf_ref" "$PTF_IMAGE"
    sudo docker tag "$ptf_ref" "$PTF_LATEST"
    sudo docker save "$PTF_IMAGE" "$PTF_LATEST" -o $S/docker-ptf.tar
    if ! sudo docker pull -q --platform linux/arm64 publicmirror.azurecr.io:443/debian:trixie 2>/dev/null; then
        sudo docker pull -q --platform linux/arm64 debian:trixie
        sudo docker tag debian:trixie publicmirror.azurecr.io:443/debian:trixie
    fi
    sudo docker save publicmirror.azurecr.io:443/debian:trixie -o $S/debian-trixie.tar
    sudo chown ubuntu:ubuntu $S/*.tar
    if ! curl -fsSL --retry 5 -o $S/qemu-efi-aarch64.deb "$AAVMF_URL" 2>/dev/null; then
        curl -fsSL --retry 5 -x "http://$(cat $S/apt-proxy)" -o $S/qemu-efi-aarch64.deb "$AAVMF_URL"
    fi
    echo "$AAVMF_SHA256  $S/qemu-efi-aarch64.deb" | sha256sum -c -
    sudo dpkg-deb -x $S/qemu-efi-aarch64.deb /opt/aavmf
    curl -fsSL --retry 5 -o $S/onie.iso "$ONIE_ISO_URL"
    echo "$ONIE_ISO_SHA256  $S/onie.iso" | sha256sum -c -

    enter onie-install
    onie_work=$HOME/onie-work
    rm -rf "$onie_work"
    mkdir -p "$onie_work"
    sudo python3 "$T0/make-vs-img.py" "$onie_work/inst" $S/sonic-vs.bin $S/onie.iso \
        /opt/aavmf/usr/share/AAVMF/AAVMF_CODE.no-secboot.fd /opt/aavmf/usr/share/AAVMF/AAVMF_VARS.fd \
        "$onie_work/disk.qcow2" > "$OUT/onie-install.log" 2>&1
    (
        set -euo pipefail
        cleanup_nbd() {
            sudo umount /mnt/esp 2>/dev/null || true
            sudo qemu-nbd -d /dev/nbd0 2>/dev/null || true
        }
        trap cleanup_nbd EXIT
        sudo qemu-nbd -d /dev/nbd0 2>/dev/null || true
        sudo qemu-nbd -c /dev/nbd0 "$onie_work/disk.qcow2"
        sleep 2
        sudo partprobe /dev/nbd0 || true
        esp=$(lsblk -nro NAME,PARTTYPE /dev/nbd0 | awk 'tolower($2)=="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"{print $1; exit}')
        sudo mkdir -p /mnt/esp
        sudo mount "/dev/$esp" /mnt/esp
        sudo mkdir -p /mnt/esp/EFI/BOOT
        sudo cp /mnt/esp/EFI/SONiC-OS/grubaa64.efi /mnt/esp/EFI/BOOT/BOOTAA64.EFI
        sudo cp /mnt/esp/EFI/debian/grub.cfg /mnt/esp/EFI/BOOT/grub.cfg
    )
    sudo mv "$onie_work/disk.qcow2" $S/sonic-vs.img
    sudo chown ubuntu:ubuntu $S/sonic-vs.img
    rm -rf "$onie_work"
else
    IMAGE_SHA256=$(sha256sum $S/sonic-vs.img.gz | cut -d' ' -f1)
    export IMAGE_SHA256
    gunzip -f $S/sonic-vs.img.gz
    sudo chown ubuntu:ubuntu $S/ceos.tar
fi
rm -rf $S/sonic-mgmt
mkdir -p $S/sonic-mgmt
curl -fsSL --retry 5 "https://codeload.github.com/canonical/sonic-mgmt/tar.gz/$(cat "$CFG/sonic-mgmt.ref")" | tar -xz -C $S/sonic-mgmt --strip-components=1
openssl rand -hex 12 > $S/tb-pass
python3 "$T0/configure_sonic_mgmt.py" $S/sonic-mgmt tb "$(cat $S/tb-pass)" --arch "$ARCH" --ceos-ver "$CEOS_VER"
rm -rf $S/testbed $S/config
cp -a "$T0/../testbed" "$CFG" $S/
rm -f $S/issue-proxy
if [ -s "$CFG/issue-states.json" ]; then
    cp "$CFG/issue-states.json" "$OUT/"
    gw=$(sudo lxc network get lxdbr0 ipv4.address | cut -d/ -f1)
    setsid nohup python3 "$T0/issue_states.py" serve --states "$CFG/issue-states.json" --host "$gw" --port 8737 \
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
        | python3 -c 'import json, sys; print("\n".join(json.load(sys.stdin)["t0_checker"]))' \
        | grep -vE '^(ptftests|acstests|saitests|scripts|k8s|sai_qualify)/' > "$OUT/files.txt"
fi
progress "$(wc -l < "$OUT/files.txt") test files"
sudo rm -rf $Q/pending $Q/claimed $Q/done $Q/finished $Q/results $Q/STOP
mkdir -p $Q/pending $Q/claimed $Q/done $Q/finished $Q/results
chmod 1777 $Q/pending $Q/claimed $Q/done $Q/finished $Q/results
target=auto
if [ "$SCOPE" = smoke ]; then target=1; fi
python3 "$T0/make_chunks.py" "$OUT/files.txt" "$CFG/durations.json" $Q/pending $target 480 "$testbeds"

enter testbeds
if [ "$ARCH" = arm64 ]; then
    (
        while [ "$(date +%s)" -lt "$HARD_STOP" ]; do
            n=0 new=0
            for pid in $(ps -eo pid,args | awk '$2=="/sbin/init" && /CEOS=1/ {print $1}'); do
                n=$((n + 1))
                r=/proc/$pid/root/run/systemd/system
                sudo test -L "$r/rsyslog.service" 2>/dev/null && continue
                sudo mkdir -p "$r" 2>/dev/null && sudo ln -sf /dev/null "$r/rsyslog.service" 2>/dev/null && sudo kill -HUP "$pid" 2>/dev/null && new=$((new + 1)) || true
            done
            if [ "$new" -gt 0 ]; then
                echo "$(date -u +%T) cEOS=$n newly_masked=$new" >> "$OUT/ceos-mask.log"
            fi
            sleep 15
        done
    ) &
    MASK_PID=$!
fi
for i in $(seq 1 "$testbeds"); do
    sudo lxc delete -f tb$i >/dev/null 2>&1 || true
    if [ "$ARCH" = arm64 ]; then
        sudo lxc launch -q u2604 tb$i -p default -p tb -s "$POOL"
    else
        sudo lxc init ubuntu:26.04 tb$i --vm -s "$POOL" -c limits.cpu="$VCPU" -c limits.memory=18GiB -d root,size=140GiB
        sudo lxc config device add tb$i share disk source=$S path=$S readonly=true
        sudo lxc config device add tb$i queue disk source=$Q path=$Q
        sudo lxc start tb$i
    fi
done
stagger=5
if [ "$ARCH" = arm64 ]; then stagger=8; fi
for i in $(seq 1 "$testbeds"); do
    ready=no
    for _ in $(seq 120); do
        if [ "$ARCH" = arm64 ]; then
            st=$(sudo lxc exec tb$i -- systemctl is-system-running 2>/dev/null || true)
            if [ "$st" = running ] || [ "$st" = degraded ]; then ready=yes; break; fi
            sleep 2
        else
            if sudo lxc exec tb$i -- true 2>/dev/null; then ready=yes; break; fi
            sleep 5
        fi
    done
    if [ "$ready" != yes ]; then
        echo "testbed did not boot" > $Q/finished/tb$i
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
    sleep "$stagger"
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
