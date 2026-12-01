#!/usr/bin/env python3
# Slices that ship a library a kept self-built ELF lists directly in DT_NEEDED (libc6 aside), read from a chisel cut's
# manifest.wall. Usage: direct-libs.py <cut-dir> <debs-dir> <skip-regex> <deb>...   Prints "<slice>\t<lib> <- <elf>".
# Needs: dpkg-deb, readelf, zstd (manifest.wall is zstd-compressed jsonwall).
import glob, json, os, re, subprocess, sys, tempfile
cut, debs, skip, names = sys.argv[1], sys.argv[2], re.compile(sys.argv[3]), sys.argv[4:]
raw = subprocess.run(["zstd", "-dc", f"{cut}/var/lib/chisel/manifest.wall"], capture_output=True, text=True).stdout
owner = {}
for line in raw.splitlines():
    d = json.loads(line)
    if d.get("kind") == "content": owner.setdefault(d["path"], set()).add(d["slice"])
def real(p):
    for _ in range(20):
        h = cut + p
        if not os.path.islink(h): return p
        t = os.readlink(h); p = os.path.normpath(t if t.startswith("/") else os.path.join(os.path.dirname(p), t))
    return p
LIB = ["/usr/lib/x86_64-linux-gnu", "/usr/lib", "/lib/x86_64-linux-gnu"]
out = {}
for n in names:
    deb = [f for f in glob.glob(f"{debs}/{n}_*.deb") if "-dbg" not in f][0]
    with tempfile.TemporaryDirectory() as w:
        subprocess.run(["dpkg-deb", "-x", deb, w], check=True)
        for root, _, fs in os.walk(w):
            for f in fs:
                h = os.path.join(root, f); rel = h[len(w):]
                if os.path.islink(h) or skip.search(rel): continue
                try:
                    with open(h, "rb") as fh:
                        if fh.read(4) != b"\x7fELF": continue
                except OSError: continue
                dyn = subprocess.run(["readelf", "-dW", h], capture_output=True, text=True).stdout
                for lib in re.findall(r"\(NEEDED\).*\[(.+?)\]", dyn):
                    for d in LIB:
                        if os.path.lexists(cut + d + "/" + lib):
                            for p in {d + "/" + lib, real(d + "/" + lib)}:
                                for s in owner.get(p, ()):
                                    if not s.startswith("libc6_"): out.setdefault(s, f"{lib} <- {rel}")
                            break
for s in sorted(out): print(f"{s}\t{out[s]}")
