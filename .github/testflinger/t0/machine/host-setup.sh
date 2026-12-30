#!/bin/bash
# Prepare the reserved machine for the testbed VMs; the last lines are TESTBEDS=, VCPU= and POOL=.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
S=/srv/share
sudo apt-get update -q
sudo apt-get install -y -q docker.io zfsutils-linux zstd python3-yaml >/dev/null
if ! sudo snap install lxd 2>/dev/null; then
    sudo snap refresh lxd || true
fi
if ! sudo lxc storage show default >/dev/null 2>&1; then
    sudo lxd init --auto --storage-backend dir
fi
spare=
if [[ $ARCH == amd64 ]]; then
    root_disk=$(lsblk -no PKNAME "$(findmnt -n -o SOURCE /)")
    spare=$(lsblk -dbn -o NAME,TYPE,SIZE,ROTA | awk -v r="$root_disk" '$2 == "disk" && $1 != r && $3 >= 200e9 && $4 == 0 {print "/dev/" $1}' | xargs)
fi
if [ -n "$spare" ]; then
    # shellcheck disable=SC2086
    if ! sudo zpool list tbpool >/dev/null 2>&1; then
        sudo zpool create -f tbpool $spare
    fi
    echo $((8 << 30)) | sudo tee /sys/module/zfs/parameters/zfs_arc_max >/dev/null
    if ! sudo lxc storage show tb >/dev/null 2>&1; then
        sudo lxc storage create tb zfs source=tbpool
    fi
    pool=tb
    pool_gb=$(( $(sudo zpool list -Hp -o free tbpool) / 1000000000 ))
else
    pool=default
    pool_gb=$(( $(df -B1 --output=avail /var/snap/lxd/common/lxd/storage-pools/default | tail -1) / 1000000000 ))
fi
if [[ $ARCH == arm64 ]]; then
    test -c /dev/kvm
    for m in ip_tables ip6_tables iptable_nat iptable_filter iptable_mangle iptable_raw ip6table_filter ip6table_nat ip6table_mangle \
             nf_nat nf_conntrack xt_conntrack xt_MASQUERADE xt_addrtype xt_mark xt_comment xt_multiport xt_nat br_netfilter \
             openvswitch 8021q bonding team team_mode_loadbalance team_mode_lacp vxlan tun vhost_net veth macvlan macvtap dummy \
             ebtables ebtable_filter ebtable_nat nf_tables nft_compat loop sch_netem ipip ip6_tunnel ip_gre ip6_gre; do
        sudo modprobe "$m" 2>/dev/null || true
    done
    sudo sysctl -q -w kernel.pty.max=8192 kernel.pid_max=4194304 fs.inotify.max_user_instances=62800 \
        fs.inotify.max_user_watches=4194304 net.core.rmem_max=509430500 net.core.rmem_default=31457280 \
        kernel.keys.maxkeys=20000 kernel.keys.maxbytes=2000000 fs.aio-max-nr=1048576 vm.max_map_count=1048576
    sudo lxc profile create t0arm
    sudo lxc profile edit t0arm < "$(dirname "$0")/arm64.yaml"
elif [ ! -f /swapfile-host ]; then
    # VM memory is shmem on the host and the VM limits nearly fill RAM.
    sudo fallocate -l 64G /swapfile-host
    sudo chmod 600 /swapfile-host
    sudo mkswap /swapfile-host >/dev/null
fi
if [[ $ARCH == amd64 ]] && ! grep -q /swapfile-host /proc/swaps; then
    sudo swapon /swapfile-host
fi
# docker sets the FORWARD policy to DROP, which leaves the LXD VMs without network.
if ! sudo iptables -C DOCKER-USER -i lxdbr0 -j ACCEPT 2>/dev/null; then
    sudo iptables -I DOCKER-USER -i lxdbr0 -j ACCEPT
fi
if ! sudo iptables -C DOCKER-USER -o lxdbr0 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null; then
    sudo iptables -I DOCKER-USER -o lxdbr0 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
fi
sudo mkdir $S /srv/queue
sudo chown ubuntu:ubuntu $S
sudo chmod 1777 /srv/queue
proxy=$(cat /etc/apt/apt.conf /etc/apt/apt.conf.d/* 2>/dev/null | grep -oP 'Acquire::http::Proxy "http://\K[^/"]+' | head -1 || true)
if [ -z "$proxy" ]; then
    echo "no apt proxy configured on the host"
    exit 1
fi
echo "$proxy" > $S/apt-proxy
mem=$(free -g | awk '/^Mem:/{print $2}')
cpu=$(nproc)
t=$(( (mem - 16) / 18 ))
if [ $(( cpu / 8 )) -lt $t ]; then t=$(( cpu / 8 )); fi
if [ $(( pool_gb / 40 )) -lt $t ]; then t=$(( pool_gb / 40 )); fi
if [[ $ARCH == arm64 && $t -gt 12 ]]; then t=12; fi
if [ "$t" -lt 1 ]; then
    echo "machine too small: mem=${mem}G cpu=$cpu pool=${pool_gb}G"
    exit 1
fi
echo "TESTBEDS=$t"
echo "VCPU=$(( cpu / t ))"
echo "POOL=$pool"
