#!/bin/bash
# Trigger for collect.sh: run, on the switch, the host-side commands that reach into the containers in ROCKDEPS_CTRS
# (docker_image_ctl.j2, show, update-containers, debug_info, config syslog, fast-reboot; see host-callers.sh).
# Usage (on the switch): sudo [ROCKDEPS_CTRS=a,b] bash hostcmds.sh  (default batch 1; ROCKDEPS_DRYRUN=1 prints the list)
# Needs: SONiC host with those containers running.
IFS=, read -r -a ctrs <<< "${ROCKDEPS_CTRS:-database,radv,eventd,mgmt-framework}"
if [ -n "${ROCKDEPS_DRYRUN:-}" ]; then echo "ctrs=${ctrs[*]}"; exit 0; fi
has() { [[ " ${ctrs[*]} " == *" $1 "* ]]; }
set -x

show services >/dev/null 2>&1
update-containers >/dev/null 2>&1

for c in "${ctrs[@]}"; do
    docker exec -i "$c" ps aux >/dev/null                     # show services
    timeout 5s docker exec "$c" echo success >/dev/null       # fast-reboot
    docker exec -i "$c" pebble services >/dev/null            # utilities_common/cli.py
    docker exec -i "$c" pgrep -x -c pebble >/dev/null         # docker_image_ctl.j2 readiness
    docker exec -i "$c" pebble signal HUP rsyslogd >/dev/null # config syslog
    docker exec -t "$c" bash -c "cat /etc/resolv.conf >/dev/null"
    docker exec "$c" touch /tmp/rockdeps-probe                # generate_dump
    docker exec "$c" mkdir -p /tmp/rockdeps-probe.d
    docker exec -i "$c" rm -rf /tmp/rockdeps-probe /tmp/rockdeps-probe.d
    docker exec -i "$c" kill -0 1                             # config syslog (kill -s SIGHUP <pid>)
done

if has database; then
    docker exec -i database sonic-db-cli PING >/dev/null
    docker exec -i database sysctl -n net.ipv4.ip_forward >/dev/null
    docker exec -i database sed --version >/dev/null
    docker exec -i database ip addr show eth0 >/dev/null
    docker exec -i database redis-cli -n 1 hgetall VIDTORID >/dev/null
    docker exec -i database redis-dump -H 127.0.0.1 -p 6379 -d 4 -y >/dev/null
fi
has eventd && docker exec -i eventd ls /etc/rsyslog.d/rsyslog_plugin_conf >/dev/null
# batch 2A: show commands that reach into teamd/nat/sflow/macsec
has teamd && { show interfaces portchannel; teamshow; } >/dev/null 2>&1
has nat && { show nat config; show nat translations; show nat statistics; } >/dev/null 2>&1
has sflow && { show sflow; show sflow interface; } >/dev/null 2>&1
has macsec && { show macsec; } >/dev/null 2>&1
exit 0
