#!/bin/bash
# Batch 2B Task 4 pipeline for one or more containers: prune the files of dropped self-built debs from the exported rootfs,
# analyze.py over the dut2+vs traces, pick-slices, minimise, add direct-libs, then cut + closure-check the list.
# Usage: analyze-2b.sh <ctr>...   env: CR (chisel-release preview checkout, default ~/.cache/rockdeps/cr/sonic), T (traces dir,
#        default batch2/traces-2b; 2C: traces-2c), TSV (dpkg -c of the debs, default batch2/selfbuilt-files-2b.tsv),
#        KEEP (keep-debs.txt), EXTRA_<ctr> (comma-separated extra roots), OUT (default ~/.cache/rockdeps/batch2/reports-2b)
# Needs: the tools next to this file, traces in ~/.cache/rockdeps/batch2/traces-2b/{dut2,vs}/<ctr>/, target/debs/resolute.
set -euo pipefail; shopt -s nullglob
here=$(cd "$(dirname "$0")" && pwd); B=$HOME/.cache/rockdeps/batch2; T=${T:-$B/traces-2b}
CR=${CR:-$HOME/.cache/rockdeps/cr/sonic}; OUT=${OUT:-$B/reports-2b}; repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}
KEEP=${KEEP:-$HOME/repos/sonic-buildimage-doc/docs/superpowers/data/2026-11-30-batch2-deps/keep-debs.txt}
TSV=${TSV:-$B/selfbuilt-files-2b.tsv}; DEBS=$repo/target/debs/resolute
declare -A DIR=([sysmgr]=dockers/docker-sysmgr [lldp]=dockers/docker-lldp [snmp]=dockers/docker-snmp
                [syncd]=platform/broadcom/docker-syncd-brcm [swss]=dockers/docker-orchagent [bgp]=dockers/docker-fpm-frr
                [dhcp_relay]=dockers/docker-dhcp-relay [pmon]=dockers/docker-platform-monitor)
mkdir -p "$OUT"
for c in "$@"; do
    keep=$(awk -v c="$c" '$1==c{$1=""; print}' "$KEEP"); [ -n "$keep" ] || { echo "no keep-debs line for $c" >&2; exit 2; }
    rootfs=$(ls "$T"/vs/$c/rootfs.tar "$T"/dut2/$c/rootfs.tar "$T"/local/$c/rootfs.tar 2>/dev/null | head -1 || true)
    # rootfs with every file of a recipe deb that is not kept removed (so dropped debs leak no static evidence)
    # the debs the ORIGINAL recipe extracts (git RECIPE_REF, default HEAD: the rewritten recipe is still uncommitted)
    orig=$OUT/$c.orig-rockcraft.yaml; git -C "$repo" show "${RECIPE_REF:-HEAD}:${DIR[$c]}/rockcraft.yaml" > "$orig"
    drop=$(grep -oP 'dpkg -x (debs/)?\K[^_ ]+(?=_)' "$orig" | grep -vxF -f <(tr ' ' '\n' <<<"$keep" | sed '/^$/d') || true)
    w=$(mktemp -d); tar -xf "$rootfs" -C "$w" 2>/dev/null || true
    for d in $drop; do grep -P "^$d\t" "$TSV" | cut -f2 | while read -r p; do rm -f "$w$p" "$w/usr$p"; done; done
    tar -C "$w" -cf "$OUT/$c.rootfs-pruned.tar" . ; rm -rf "$w"
    ev=EXTRA_$c
    python3 "$here/analyze.py" --rootfs "$OUT/$c.rootfs-pruned.tar" --trace "$T"/dut2/$c/trace-*.txt "$T"/vs/$c/trace-*.txt \
        --contents "$HOME"/.cache/rockdeps/contents/*.gz --chisel-release "$CR" --recipe "$orig" \
        --extra-roots "${!ev:-}" --self-built "$(tr ' ' ',' <<<"$keep" | sed 's/^,//')" --out "$OUT/$c.md" 2>"$OUT/$c.analyze.log"
    python3 "$here/pick-slices.py" "$OUT/$c.md" --drop "${DROP_RE:-^$}" > "$OUT/$c.picked.tsv"
    cut -f1 "$OUT/$c.picked.tsv" | grep -vE "^(NO-SDF|UNCOVERED-PATHS)$" | sort -u > "$OUT/$c.picked.txt"
    python3 "$here/analyze.py" minimise --chisel-release "$CR" "$OUT/$c.picked.txt" > "$OUT/$c.min.txt"
    rm -rf "$OUT/cut-$c"; mkdir -p "$OUT/cut-$c"; chisel cut --release "$CR" --root "$OUT/cut-$c" $(cat "$OUT/$c.min.txt") base-files_base base-files_chisel base-passwd_data > "$OUT/cut-$c.log" 2>&1
    python3 "$here/direct-libs.py" "$OUT/cut-$c" "$DEBS" "${SKIP:-^$}" $keep > "$OUT/$c.direct.tsv"
    cut -f1 "$OUT/$c.direct.tsv" | cat - "$OUT/$c.min.txt" | sort -u > "$OUT/$c.slices.txt"
    echo "== $c: $(wc -l < "$OUT/$c.slices.txt") slices; NO-SDF: $(grep -c NO-SDF "$OUT/$c.picked.tsv" || true)"
    grep NO-SDF "$OUT/$c.picked.tsv" | cut -f2,3 | sed 's/^/   NO-SDF /' || true
done
