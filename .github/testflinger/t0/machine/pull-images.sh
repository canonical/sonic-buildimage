#!/bin/bash
set -euo pipefail
pins=$1 share=$2 ceos=$3 mgmt=$4
dc=$(mktemp -d -p /dev/shm)
trap 'sudo rm -rf "$dc"' EXIT
printf '%s' "$GH_TOKEN" | sudo env DOCKER_CONFIG="$dc" docker login ghcr.io -u token --password-stdin >/dev/null
unset GH_TOKEN

save_image() {
    local name=$1 alias=$2 ref
    if [ "$name" = ceos ]; then
        ref=$ceos
    else
        ref=$(cat "$pins/$name.ref")
        [[ $ref =~ /$name@sha256:[0-9a-f]{64}$ ]] || { echo "Invalid $name pin" >&2; exit 1; }
    fi
    echo "Loading $ref as $alias"
    sudo env DOCKER_CONFIG="$dc" docker pull -q --platform "linux/${pins##*/}" "$ref"
    sudo docker tag "$ref" "$alias"
    sudo docker save "$alias" > "$share/$name.tar"
}

ceos_alias=ceosimage:4.32.5M-1
if [[ ${pins##*/} == arm64 ]]; then ceos_alias=ceosimage:4.34.9.2M-1; fi
save_image ceos "$ceos_alias"
save_image docker-sonic-mgmt "$mgmt"
save_image docker-ptf sonicdev-microsoft.azurecr.io:443/docker-ptf:202605
