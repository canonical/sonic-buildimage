#!/bin/bash
# Fetch a Testflinger job's results into <dir>: tf-results.json, the job artifacts under upload/artifacts/, and the
# JUnit tree from them under results/.
# usage: fetch.sh <job id> <dir>
set -uo pipefail
job=$1 dir=$2
mkdir -p "$dir/results" "$dir/upload"
testflinger results "$job" > "$dir/tf-results.json" || true
if testflinger artifacts --filename "$dir/artifacts.tgz" "$job"; then
    tar -xzf "$dir/artifacts.tgz" -C "$dir/upload"
    rm -f "$dir/artifacts.tgz"
fi
if [ -f "$dir/upload/artifacts/results.tar.zst" ]; then
    zstd -dc "$dir/upload/artifacts/results.tar.zst" | tar -x -C "$dir/results" --strip-components=1
fi
