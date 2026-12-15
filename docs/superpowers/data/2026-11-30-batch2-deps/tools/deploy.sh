#!/bin/bash
# Load a locally built rock (target/<rock>.gz) onto a switch as <rock>:b2a, keep the old :latest as <rock>:pre2a,
# then recreate the container from it with /var/tmp/swap.sh. Usage: deploy.sh <ssh-host|vs> <rock> <container>
# env: ROCKDEPS_REPO. Needs: docker, ssh; on the switch swap.sh in /var/tmp (copied here). Idempotent.
set -euo pipefail
host=$1 rock=$2 ctr=$3 repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}
here=$(cd "$(dirname "$0")" && pwd)
if [ "$host" = vs ]; then read -r -a SSH <<< "$($HOME/.cache/rockdeps/tools/vs-vm.sh ssh-prefix)"; read -r -a SCP <<< "$($HOME/.cache/rockdeps/tools/vs-vm.sh scp-prefix)"; dest=sonic-vs
else SSH=(ssh "$host"); SCP=(scp -q); dest=$host; fi
"${SCP[@]}" "$here/swap.sh" "$here/validate.sh" "$dest:/var/tmp/"
"${SSH[@]}" "sudo bash /var/tmp/validate.sh --save-pre $ctr" </dev/null
"${SSH[@]}" "docker image inspect $rock:pre2a >/dev/null 2>&1 || docker tag $rock:latest $rock:pre2a" </dev/null
id=$(docker load -i "$repo/target/$rock.gz" | sed -n 's/^Loaded image: //p' | head -1)
docker save "$id" | gzip -1 | "${SSH[@]}" "gunzip | docker load >/dev/null && docker tag $id $rock:b2a"
"${SSH[@]}" "bash /var/tmp/swap.sh $ctr $rock:b2a; sleep 30; docker inspect -f '{{.Config.Image}} {{.State.Status}}' $ctr; docker exec $ctr pebble services" </dev/null
