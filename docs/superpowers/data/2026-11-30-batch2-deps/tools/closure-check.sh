#!/bin/bash
# Assemble <cut rootfs> + the kept self-built debs, then list every ELF whose DT_NEEDED does not resolve in it.
# Usage: closure-check.sh <cut-dir> <debs-dir> <deb-name>...   (env SKIP: regex of paths to ignore, e.g. orchagent)
# Needs: dpkg-deb, readelf. Prints "MISSING <lib> <- <elf>"; exit 1 if any.
set -uo pipefail
cut=$1 debs=$2; shift 2
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
cp -a "$cut/." "$w/"
for d in "$@"; do dpkg-deb -x "$(ls "$debs"/${d}_*.deb | grep -v -- -dbg | head -1)" "$w"; done
for p in lib bin sbin; do [ -d "$w/$p" ] && [ ! -L "$w/$p" ] && { cp -a "$w/$p/." "$w/usr/$p/"; rm -rf "$w/$p"; ln -s usr/$p "$w/$p"; }; done
rc=0
while IFS= read -r f; do
    rel=${f#$w}; [[ -n "${SKIP:-}" && "$rel" =~ $SKIP ]] && continue
    out=$(readelf -dW "$f" 2>/dev/null) || continue
    rp=$(sed -n 's/.*(R\(UN\)\?PATH).*\[\(.*\)\]/\2/p' <<<"$out" | tr ':' ' ' | sed "s#\$ORIGIN#$(dirname "$rel")#g")
    for lib in $(sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' <<<"$out"); do
        ok=0; for d in $rp /usr/lib/x86_64-linux-gnu /usr/lib /usr/local/lib /usr/lib/x86_64-linux-gnu/rsyslog; do [ -e "$w$d/$lib" ] && { ok=1; break; }; done
        [ $ok = 1 ] || { echo "MISSING $lib <- $rel"; rc=1; }
    done
done < <(find "$w" -type f \( -perm -u+x -o -name '*.so*' \) -exec sh -c 'head -c4 "$1" | grep -q ELF && echo "$1"' _ {} \;)
exit $rc
