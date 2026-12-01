#!/bin/bash
# Recreate one SONiC container from <image> (tagged :latest), keeping the systemd unit; database cascades, so restart it whole.
# Usage (on switch): swap.sh <ctr> <image>   Needs: sudo, docker.
set -u
ctr=$1 img=$2 repo=${2%%:*}
docker tag "$img" "$repo:latest"
if [ "$ctr" = database ]; then
    sudo systemctl stop database; docker rm -f database >/dev/null 2>&1; sudo systemctl reset-failed
    sudo systemctl start database; sleep 20
    sudo systemctl start radv eventd mgmt-framework bgp swss syncd snmp lldp teamd pmon sysmgr gnmi nat sflow macsec dhcp_relay gbsyncd 2>/dev/null
else
    sudo systemctl stop "$ctr"; docker rm -f "$ctr" >/dev/null 2>&1; sudo systemctl reset-failed "$ctr" 2>/dev/null; sudo systemctl start "$ctr"
fi
