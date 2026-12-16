#!/bin/bash
# One vms-kvm-t0 testbed in an LXD VM or arm64 container, then chunks from /srv/queue; usage: tb-run.sh <label> (as root).
# verdict.py next to this script and ../config/known-failures.yaml pick the files to rerun.
set -euxo pipefail
LABEL=$1
HERE=$(dirname "$(readlink -f "$0")")
ARCH=$(dpkg --print-architecture)
U=tb H=/home/tb S=/srv/share Q=/srv/queue TB=vms-kvm-t0 DUT=vlab-01
R=$Q/results/$LABEL
mkdir -p "$R" $Q/claimed $Q/done $Q/finished
current=""
finish() {
    local rc=$?
    set +e
    if [ -n "$current" ] && [ -f "$Q/claimed/$current.$LABEL" ]; then
        case $current in
            *.retry) mv "$Q/claimed/$current.$LABEL" "$Q/done/$current.$LABEL" ;;
            *) mv "$Q/claimed/$current.$LABEL" "$Q/pending/$current.retry" ;;
        esac
    fi
    echo "$rc" > "$Q/finished/$LABEL"
}
trap finish EXIT
export DEBIAN_FRONTEND=noninteractive
if [ "$ARCH" != arm64 ]; then
    # The LXD VM image keeps a 70G root partition on the 140G disk.
    growpart /dev/sda 1 || true
    resize2fs /dev/sda1 || true
    if ! grep -q /swapfile /proc/swaps; then
        fallocate -l 8G /swapfile
        chmod 600 /swapfile
        mkswap /swapfile >/dev/null
        swapon /swapfile
    fi
fi
if ! id $U >/dev/null 2>&1; then
    useradd -m -s /bin/bash $U
fi
set +x
echo "$U:$(cat $S/tb-pass)" | chpasswd
set -x
echo "$U ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$U
chmod 440 /etc/sudoers.d/$U
# Without the https line apt sends https through the lab proxy, which cannot resolve download.docker.com.
if [ -s $S/apt-proxy ]; then
    printf 'Acquire::http::Proxy "http://%s/";\nAcquire::https::Proxy "DIRECT";\n' "$(cat $S/apt-proxy)" > /etc/apt/apt.conf.d/90proxy
fi
# vm_set installs docker-ce with apt-key, gone in 26.04, unless a docker apt source already exists.
install -d -m 0755 /etc/apt/keyrings
if [ ! -s /etc/apt/keyrings/docker.asc ]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
fi
cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: resolute
Components: stable
Architectures: $ARCH
Signed-By: /etc/apt/keyrings/docker.asc
EOF
# A daily upgrade restarts openvswitch, which drops the testbed flows.
systemctl disable --now apt-daily-upgrade.timer apt-daily.timer unattended-upgrades >/dev/null 2>&1 || true
apt-get update -q
pkgs=(docker-ce docker-ce-cli containerd.io libvirt-daemon-system openvswitch-switch
      bridge-utils j2cli sshpass net-tools ethtool python3-pip python3-yaml xz-utils openssh-server)
if [ "$ARCH" = arm64 ]; then
    pkgs+=(libvirt-clients qemu-system-arm ifupdown vlan acl python3-libvirt python3-lxml iproute2 util-linux curl)
else
    pkgs+=(qemu-system-x86)
fi
apt-get install -y -q "${pkgs[@]}" >/dev/null
usermod -aG docker,libvirt,kvm $U
systemctl enable --now ssh docker libvirtd
# ovsdb-server first starts before the ovs-vswitchd alternative exists, and systemd stops retrying.
systemctl reset-failed ovsdb-server ovs-vswitchd openvswitch-switch || true
systemctl restart openvswitch-switch
ovs-vsctl show >/dev/null
mkdir -p $H/sonic-vm/images $H/veos-vm/images
if [ "$ARCH" = arm64 ]; then
    [ -s /opt/aavmf/usr/share/AAVMF/AAVMF_CODE.no-secboot.fd ] || dpkg-deb -x $S/qemu-efi-aarch64.deb /opt/aavmf
    grep -q '^security_driver = "none"' /etc/libvirt/qemu.conf || echo 'security_driver = "none"' >> /etc/libvirt/qemu.conf
    systemctl restart libvirtd
    for kv in net.bridge.bridge-nf-call-arptables=0 net.bridge.bridge-nf-call-ip6tables=0 net.bridge.bridge-nf-call-iptables=0 \
              net.ipv6.route.max_size=16384 net.ipv4.neigh.default.gc_thresh1=8192 net.ipv6.neigh.default.gc_thresh1=8192 \
              net.ipv4.neigh.default.gc_thresh2=16384 net.ipv6.neigh.default.gc_thresh2=16384 \
              net.ipv4.neigh.default.gc_thresh3=32768 net.ipv6.neigh.default.gc_thresh3=32768; do
        sysctl -q -w "$kv" || true
    done
    mkdir -p /opt/sonic-testbed && echo -n 1 > /opt/sonic-testbed/.host_setup_done
    setfacl -m u:libvirt-qemu:x $H
fi
if [ ! -s $H/sonic-vm/images/sonic-vs.img ]; then
    cp $S/sonic-vs.img $H/sonic-vm/images/sonic-vs.img
fi
for t in ceos docker-sonic-mgmt docker-ptf; do docker load -q -i "$S/$t.tar"; done
if [ -s $S/debian-trixie.tar ]; then
    docker load -q -i $S/debian-trixie.tar
elif ! docker image inspect publicmirror.azurecr.io:443/debian:trixie >/dev/null 2>&1; then
    docker pull -q publicmirror.azurecr.io:443/debian:trixie
fi
if [ ! -d $H/sonic-mgmt ]; then
    cp -a $S/sonic-mgmt $H/sonic-mgmt
fi
chown -R $U:$U $H
if ! ip link show br1 >/dev/null 2>&1; then
    (cd $H/sonic-mgmt/ansible; ./setup-management-network.sh >/dev/null)
fi
docker rm -f sonic-mgmt >/dev/null 2>&1 || true
proxy=""
if [ -s $S/issue-proxy ]; then
    proxy="-e SONIC_AUTOMATION_PROXY_GITHUB_ISSUES_URL=$(cat $S/issue-proxy)"
fi
su - $U -c "cd $H/sonic-mgmt && ./setup-container.sh -n sonic-mgmt -i sonicdev-microsoft.azurecr.io:443/docker-sonic-mgmt:latest -d /data $proxy" | tail -3
mgmt() { docker exec --user $U sonic-mgmt bash -c "$1"; }
tbcli="cd /data/sonic-mgmt/ansible && ./testbed-cli.sh -t vtestbed.yaml -m veos_vtb"
mgmt "$tbcli add-topo $TB password.txt" > "$R/add-topo.log" 2>&1
mgmt "$tbcli deploy-mg $TB veos_vtb password.txt" > "$R/deploy-mg.log" 2>&1
echo "TESTBED READY $(date -Is)"
run_files() {
    local dir=$1
    shift
    mgmt "cd /data/sonic-mgmt/tests && ./run_tests.sh -n $TB -d $DUT -f vtestbed.yaml -i ../ansible/veos_vtb -t t0,any -e --device_type=vs -m individual -O -p logs/$dir -c '$*'" \
        > "$H/run_tests.log" 2>&1 || true
    mkdir -p "$R/$dir"
    cp -a "$H/sonic-mgmt/tests/logs/$dir/." "$R/$dir/" 2>/dev/null || true
    cp "$H/run_tests.log" "$R/$dir/run_tests.log"
}
while [ ! -e $Q/STOP ]; do
    current=""
    for p in "$Q"/pending/*; do
        if [ ! -e "$p" ]; then
            continue
        fi
        c=${p##*/}
        if mv "$p" "$Q/claimed/$c.$LABEL" 2>/dev/null; then current=$c; break; fi
    done
    if [ -z "$current" ]; then
        break
    fi
    mapfile -t files < "$Q/claimed/$current.$LABEL"
    start=$(date +%s)
    run_files "$current" "${files[@]}"
    echo "$start $(date +%s)" > "$R/$current.time"
    mapfile -t rerun < <(python3 "$HERE/verdict.py" rerun-files --chunk-dir "$R/$current" --known "$HERE/../config/known-failures.yaml")
    if [ "${#rerun[@]}" -gt 0 ]; then
        mgmt "$tbcli deploy-mg $TB veos_vtb password.txt" > "$R/$current.deploy-mg.log" 2>&1 || true
        run_files "$current.rerun" "${rerun[@]}"
    fi
    mv "$Q/claimed/$current.$LABEL" "$Q/done/$current.$LABEL"
    current=""
done
echo "QUEUE DONE $(date -Is)"
