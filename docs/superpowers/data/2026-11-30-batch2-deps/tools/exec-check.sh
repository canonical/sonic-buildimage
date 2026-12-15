#!/bin/bash
# Every path a container exec'd during the baseline traces (EXEC lines) must exist in the new rock image, unless it
# belongs to a dropped/filtered component (env SKIP: regex of paths to ignore). Catches lost alternatives symlinks.
# Usage: exec-check.sh <rock> <trace>...   Needs: docker, target/<rock>.gz loaded as <rock>:latest. Exit 1 on any miss.
set -uo pipefail
rock=$1; shift
w=$(mktemp -d); trap 'rm -rf "$w"; docker rm -f execcheck-$rock >/dev/null 2>&1' EXIT
docker create --name execcheck-$rock "$rock:latest" >/dev/null && docker export execcheck-$rock | tar -x -C "$w" 2>/dev/null
miss=0
for p in $(grep -h '^EXEC ' "$@" | awk '{print $2}' | sort -u); do
    [ -n "${SKIP:-}" ] && [[ $p =~ $SKIP ]] && continue
    # usrmerge: /bin, /sbin, /lib are symlinks into /usr in the rock
    [ -e "$w$p" ] || [ -L "$w$p" ] || [ -e "$w/usr$p" ] || { echo "MISSING $p"; miss=1; }
done
[ $miss = 0 ] && echo "PASS all exec'd paths present"; exit $miss
