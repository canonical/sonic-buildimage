#!/usr/bin/env python3
# Which self-built debs a container really uses: traced paths plus the DT_NEEDED closure of traced ELFs and extra
# roots, mapped to the deb that ships them. Usage: selfbuilt-used.py <rootfs dir> <files.tsv> <extra-root,...> <trace>...
# files.tsv: "<deb>\t<path>" (dpkg -c of target/debs). Needs: readelf.
import os, re, subprocess, sys, collections
root, tsv, extra, traces = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
own = collections.defaultdict(set)
for l in open(tsv):
    d, p = l.rstrip("\n").split("\t")
    for a in (p, re.sub(r"^/(bin|sbin|lib)/", r"/usr/\1/", p)): own[a].add(d)
def real(p):
    for _ in range(40):
        h = root + p
        if not os.path.islink(h): return p
        t = os.readlink(h); p = os.path.normpath(t if t.startswith("/") else os.path.join(os.path.dirname(p), t))
    return p
LIB = ["/usr/lib/x86_64-linux-gnu", "/lib/x86_64-linux-gnu", "/usr/lib", "/lib", "/usr/local/lib"]
seen, used = set(), collections.defaultdict(set)
def walk(p, why):
    p = real(p)
    if p in seen: return
    seen.add(p)
    for d in own.get(p, ()): used[d].add(why)
    try:
        with open(root + p, "rb") as f:
            if f.read(4) != b"\x7fELF": return
    except OSError: return
    out = subprocess.run(["readelf", "-dW", root + p], capture_output=True, text=True).stdout
    rp = [x.replace("$ORIGIN", os.path.dirname(p)) for m in re.findall(r"\((?:RUNPATH|RPATH)\).*\[(.+?)\]", out) for x in m.split(":")]
    for lib in re.findall(r"\(NEEDED\).*\[(.+?)\]", out):
        for d in rp + LIB:
            if os.path.lexists(root + d + "/" + lib): walk(d + "/" + lib, why); break
for t in traces:
    for l in open(t):
        k, _, p = l.strip().partition(" ")
        if k in ("EXEC", "OPEN") and p.startswith("/"): walk(os.path.normpath(p), f"{k.lower()} {p}")
for p in filter(None, extra.split(",")): walk(p, f"root {p}")
for d in sorted(own_d for own_d in {x for s in own.values() for x in s}):
    if d in used: print(f"USED\t{d}\t{sorted(used[d])[0]}")
