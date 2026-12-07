#!/bin/bash
# Batch 2B Task 4 final list: analyze-2b.sh's <ctr>.slices.txt with gnu-coreutils_X mapped to coreutils_X, plus the slices
# every chiselled rock carries for non-traced consumers (see SUMMARY-2b-zh.md), minimised, then cut + closure-checked.
# Usage: finalize-2b.sh <ctr> [extra-slice...]   env: CR, OUT as analyze-2b.sh; SKIP (closure-check ignore regex)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); c=$1; shift
CR=${CR:-$HOME/.cache/rockdeps/cr/sonic}; OUT=${OUT:-$HOME/.cache/rockdeps/batch2/reports-2b}; repo=${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage}
KEEP=${KEEP:-$HOME/repos/sonic-buildimage-doc/docs/superpowers/data/2026-11-30-batch2-deps/keep-debs.txt}
# chisel root + users; shell tools run by host-side `docker exec` (generate_dump touch/mkdir/rm), sonic-mgmt (cat/cp/tail/
# chmod/ls/sleep/echo) and `#!/usr/bin/env bash` shebangs; jq for readiness_probe.sh; yaml/cffi for containercfgd + sonic-cfggen
common="base-files_base base-files_chisel base-passwd_data coreutils_cat coreutils_chmod coreutils_cp-bin coreutils_echo
coreutils_env coreutils_ls-bin coreutils_mkdir coreutils_rm-bin coreutils_sleep coreutils_tail coreutils_touch jq_bins
python3-yaml_libs python3-cffi-backend_libs"
{ sed 's/^gnu-coreutils_/coreutils_/' "$OUT/$c.min.txt"; tr ' ' '\n' <<<"$common $*"; } | sed '/^$/d' | sort -u > "$OUT/$c.pre.txt"
# minimise the evidence list, then add back the libraries kept self-built ELFs link directly (explicit, batch-1 convention)
{ python3 "$here/analyze.py" minimise --chisel-release "$CR" "$OUT/$c.pre.txt"; cut -f1 "$OUT/$c.direct.tsv"; } | sort -u > "$OUT/$c.final.txt"
# keep the chisel root slices even if minimise considers them implied (radv/2A convention)
for s in base-files_base base-files_chisel base-passwd_data; do grep -qx "$s" "$OUT/$c.final.txt" || echo "$s" >> "$OUT/$c.final.txt"; done
sort -u -o "$OUT/$c.final.txt" "$OUT/$c.final.txt"
rm -rf "$OUT/final-cut-$c"; mkdir -p "$OUT/final-cut-$c"
chisel cut --release "$CR" --root "$OUT/final-cut-$c" $(cat "$OUT/$c.final.txt") > "$OUT/final-cut-$c.log" 2>&1 || { tail -3 "$OUT/final-cut-$c.log"; exit 1; }
keep=$(awk -v c="$c" '$1==c{$1=""; print}' "$KEEP")
SKIP=${SKIP:-} bash "$here/closure-check.sh" "$OUT/final-cut-$c" "$repo/target/debs/resolute" $keep > "$OUT/$c.closure.txt" && cl=OK || cl="MISSING $(wc -l < "$OUT/$c.closure.txt")"
echo "== $c: $(wc -l < "$OUT/$c.final.txt") slices, cut OK, closure $cl"
