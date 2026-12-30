#!/bin/bash
set -euo pipefail
arch=$1
for image in docker-sonic-mgmt docker-ptf; do
    docker load -i "target/$image.gz"
    platform=$(docker image inspect -f '{{.Os}}/{{.Architecture}}' "$image:latest")
    [[ $platform == "linux/$arch" ]] || { echo "$image: unexpected platform $platform" >&2; exit 1; }
    if [[ $image == docker-sonic-mgmt ]]; then
        docker run --rm --network none --entrypoint /opt/venv/bin/python3 "$image" -c \
            'import ansible; from sonic_grpc.gnoi import GnoiClient, file_pb2, file_pb2_grpc, system_pb2'
    else
        docker run --rm --network none --entrypoint /usr/bin/python "$image" -c \
            'import nnpy, ptf.netutils, scapy.all; print(ptf.netutils.get_mac("lo"))'
        docker run --rm --network none --entrypoint /bin/sh "$image" -ec '
            test -x /usr/local/bin/ptf
            test -x /usr/local/bin/ptf_nn_agent.py
            test -r /opt/ptf_nn_agent.py
            test -x /ptf_tgen/ptf_tgen.sh
            test -x /etc/init.d/tacacs_plus
        '
    fi
    id=$(docker image inspect -f '{{.Id}}' "$image:latest")
    echo "- $image ($arch): built $id" | tee -a "$GITHUB_STEP_SUMMARY"
done
