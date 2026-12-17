#!/bin/bash
# Compute GHCR tags, probe cache, and build native arm64 docker-sonic-mgmt / docker-ptf images.
set -euo pipefail
SELF=$(readlink -f "$0")
CLEANUP=()
trap '[ "${#CLEANUP[@]}" -eq 0 ] || rm -rf "${CLEANUP[@]}"' EXIT

declare -A TREE_CACHE
lookup_sha() {
    local repo=$1 cur=$2 path=$3 opt=${4:-0} part next parts
    IFS=/ read -ra parts <<< "$path"
    for part in "${parts[@]}"; do
        if [ -z "${TREE_CACHE[$cur]+x}" ]; then
            TREE_CACHE[$cur]=$(gh api "repos/$repo/git/trees/$cur")
        fi
        next=$(jq -r --arg p "$part" '.tree[] | select(.path == $p) | .sha' <<< "${TREE_CACHE[$cur]}")
        if [ -z "$next" ]; then
            if [ "$opt" = 1 ]; then REPLY="<absent>"; return 0; fi
            echo "$path not found at $2" >&2; return 1
        fi
        cur=$next
    done
    REPLY=$cur
}

hash_paths() {
    local repo=$1 sha=$2 buf spec p opt
    shift 2
    buf="script=$(sha256sum "$SELF" | cut -d' ' -f1)"$'\n'
    for spec in "$@"; do
        p=${spec%\?}
        opt=0; if [ "$p" != "$spec" ]; then opt=1; fi
        lookup_sha "$repo" "$sha" "$p" "$opt"
        buf+="$p=$REPLY"$'\n'
    done
    REPLY="arm64-$(printf '%s' "$buf" | sha256sum | cut -c1-12)"
}

cmd_tags() {
    local repo=$1 sha=$2 mgmt ptf
    hash_paths "$repo" "$sha" dockers/docker-sonic-mgmt scripts/github_get.py src/sonic-device-data device src/sonic-py-common
    mgmt=$REPLY
    hash_paths "$repo" "$sha" dockers/docker-ptf src/ptf-py3 src/ptf-py3.patch? files/apt/apt.conf.d
    ptf=$REPLY
    echo "$mgmt $ptf"
}

cmd_missing() {
    local repo_lc=${1,,} mgmt_tag=$2 ptf_tag=$3 dc need_mgmt=false need_ptf=false
    dc=$(mktemp -d); CLEANUP+=("$dc")
    printf '%s' "$GH_TOKEN" | DOCKER_CONFIG="$dc" docker login ghcr.io -u token --password-stdin >/dev/null
    if [ -n "$mgmt_tag" ] && [ "$mgmt_tag" != - ] && ! DOCKER_CONFIG="$dc" docker manifest inspect "ghcr.io/$repo_lc/docker-sonic-mgmt:$mgmt_tag" >/dev/null 2>&1; then need_mgmt=true; fi
    if [ -n "$ptf_tag" ] && [ "$ptf_tag" != - ] && ! DOCKER_CONFIG="$dc" docker manifest inspect "ghcr.io/$repo_lc/docker-ptf:$ptf_tag" >/dev/null 2>&1; then need_ptf=true; fi
    echo "$need_mgmt $need_ptf"
}

stage_mgmt() {
    local repo=$1 deps=$2 ctx=$3 debs=() whls=() wnames=()
    mkdir -p "$ctx/files" "$ctx/debs"
    cp -a "$repo/dockers/docker-sonic-mgmt/." "$ctx/" && rm -f "$ctx/Dockerfile.j2"
    cp -a "$repo/scripts/github_get.py" "$ctx/files/github_get.py"
    mapfile -t debs < <(find "$deps" -type f -name 'sonic-device-data_*.deb' | sort)
    [ "${#debs[@]}" -gt 0 ] || { echo "no sonic-device-data_*.deb under $deps" >&2; return 1; }
    cp -a "${debs[@]}" "$ctx/debs/"
    mapfile -t whls < <(find "$deps" -type f -name 'sonic_py_common-*.whl' | sort)
    if [ "${#whls[@]}" -gt 0 ]; then
        mkdir -p "$ctx/python-wheels" && cp -a "${whls[@]}" "$ctx/python-wheels/"
        for w in "${whls[@]}"; do wnames+=("$(basename "$w")"); done
    fi
    (cd "$repo" && DEFAULT_CONTAINER_REGISTRY="" docker_sonic_mgmt_whls="${wnames[*]}" \
        j2 dockers/docker-sonic-mgmt/Dockerfile.j2) > "$ctx/Dockerfile"
}

stage_ptf() {
    local repo=$1 ctx=$2
    mkdir -p "$ctx/files/apt/apt.conf.d"
    cp -a "$repo/dockers/docker-ptf/." "$ctx/" && rm -f "$ctx/Dockerfile.j2"
    cp -a "$repo/files/apt/apt.conf.d/"{no-check-valid-until,apt-timeout-n-retries} "$ctx/files/apt/apt.conf.d/"
    printf 'deb http://deb.debian.org/debian %s main contrib non-free non-free-firmware\n' bookworm bookworm-updates > "$ctx/sources.list.arm64"
    echo 'deb http://deb.debian.org/debian-security bookworm-security main contrib non-free non-free-firmware' >> "$ctx/sources.list.arm64"
    [ -e "$repo/src/ptf-py3/setup.py" ] || [ -e "$repo/src/ptf-py3/pyproject.toml" ] || { echo "src/ptf-py3 not checked out" >&2; return 1; }
    cp -a "$repo/src/ptf-py3" "$ctx/ptf-py3" && rm -rf "$ctx/ptf-py3/.git"
    if [ -f "$repo/src/ptf-py3.patch/series" ]; then
        while IFS= read -r line || [ -n "$line" ]; do
            read -r p _ <<< "${line%%#*}"
            if [ -n "$p" ]; then patch -t -p1 -d "$ctx/ptf-py3" < "$repo/src/ptf-py3.patch/$p"; fi
        done < "$repo/src/ptf-py3.patch/series"
    fi
    (cd "$repo" && DEFAULT_CONTAINER_REGISTRY="" CONFIGURED_ARCH=arm64 MULTIARCH_QEMU_ENVIRON=n \
        PTF_ENV_PY_VER=py3 docker_ptf_debs="" docker_ptf_whls="" j2 dockers/docker-ptf/Dockerfile.j2) | awk '
        /^COPY \\$/ { hold = $0; next }
        hold != "" {
            if ($0 ~ /^[[:space:]]*(debs\/[[:space:]]+)*debs\/$/) { hold = ""; next }
            print hold; hold = ""
        }
        /^RUN apt install .*p4lang-pi.*amd64\.deb/ { next }
        /^RUN echo "\/usr\/lib\/python3\/dist-packages\/saithrift-/ { next }
        !ins && (/^# pip is only needed to assemble the virtualenv\./ || /^# There are some scripts like supervisorctl/) {
            print "COPY ptf-py3/ /tmp/ptf-py3/"
            print "RUN SETUPTOOLS_SCM_PRETEND_VERSION=0.10.0.post0 /root/env-python3/bin/pip3 install --no-deps /tmp/ptf-py3 && rm -rf /tmp/ptf-py3\n"
            ins = 1
        }
        { gsub(/GO_ARCH=amd64/, "GO_ARCH=arm64"); gsub(/INFLUXDB_ARCH=linux_amd64/, "INFLUXDB_ARCH=linux_arm64"); print }
        END { if (hold != "") print hold; if (!ins) { print "ptf-py3 insertion anchor not found" > "/dev/stderr"; exit 1 } }
    ' > "$ctx/Dockerfile"
}

cmd_build() {
    local repo=$1 deps=$2 out=$3 mgmt_img=$4 ptf_img=$5 src_repo=${6:-} sha=${7:-} tmp labels=() p1="" p2="" rc=0
    tmp=$(mktemp -d); CLEANUP+=("$tmp"); mkdir -p "$out"
    if [ -n "$src_repo" ]; then labels+=(--label "org.opencontainers.image.source=https://github.com/$src_repo"); fi
    if [ -n "$sha" ]; then labels+=(--label "org.opencontainers.image.revision=$sha"); fi
    run_one() {
        local arch
        if ! docker build "${labels[@]}" -t "$2" "$3" >"$out/build-$1.log" 2>&1; then
            echo "=== $1 build failed ===" >&2; tail -n 80 "$out/build-$1.log" >&2; return 1
        fi
        arch=$(docker image inspect -f '{{.Architecture}}' "$2")
        [ "$arch" = arm64 ] || { echo "$1 arch is $arch, expected arm64" >&2; return 1; }
    }
    if [ "$mgmt_img" != - ]; then stage_mgmt "$repo" "$deps" "$tmp/sm"; run_one sonic-mgmt "$mgmt_img" "$tmp/sm" & p1=$!; fi
    if [ "$ptf_img" != - ]; then stage_ptf "$repo" "$tmp/ptf"; run_one ptf "$ptf_img" "$tmp/ptf" & p2=$!; fi
    [ -n "$p1$p2" ] || { echo "nothing to build" >&2; return 1; }
    if [ -n "$p1" ]; then wait "$p1" || rc=1; fi
    if [ -n "$p2" ]; then wait "$p2" || rc=1; fi
    if [ "$rc" -ne 0 ]; then return 1; fi
    if [ "$ptf_img" != - ]; then
        docker run --rm --entrypoint /usr/bin/python "$ptf_img" -c 'import ptf, ptf.netutils; print("ptf ok:", ptf.__file__, ptf.netutils.get_mac("lo"))'
        docker run --rm --entrypoint test "$ptf_img" -x /usr/local/bin/ptf -a -x /usr/local/bin/ptf_nn_agent.py
    fi
}

case "${1:-}" in
    tags) shift; cmd_tags "$@" ;;
    missing) shift; cmd_missing "$@" ;;
    stage) shift; if [ "$2" != - ]; then stage_mgmt "$1" "$2" "$3/sm"; fi; stage_ptf "$1" "$3/ptf" ;;
    build) shift; cmd_build "$@" ;;
    *) echo "usage: $0 {tags|missing|stage|build} ..." >&2; exit 2 ;;
esac
