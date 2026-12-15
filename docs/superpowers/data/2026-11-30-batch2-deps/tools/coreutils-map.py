#!/usr/bin/env python3
# Map the commands a container exec'd (trace EXEC lines) to the coreutils_<slice> that ships them: on 26.04 /usr/bin/<cmd>
# resolves to rust coreutils (no slices), so analyze.py reports NO-SDF; the gnu ones come from coreutils_X -> coreutils-from-gnu_X.
# Usage: coreutils-map.py <chisel-release> <trace>...   Prints one slice per line. Needs: PyYAML.
import sys, yaml
rel, traces = sys.argv[1], sys.argv[2:]
cu = yaml.safe_load(open(f"{rel}/slices/coreutils.yaml"))["slices"]
fg = yaml.safe_load(open(f"{rel}/slices/coreutils-from-gnu.yaml"))["slices"]
prov = {}
for s, body in cu.items():
    for e in body.get("essential") or {}:
        pkg, sl = e.split("_", 1)
        if pkg == "coreutils-from-gnu" and sl in fg:
            for p in fg[sl].get("contents") or {}:
                prov.setdefault(p.rsplit("/", 1)[-1], []).append(s)
ex = {l.split()[1].rsplit("/", 1)[-1] for t in traces for l in open(t) if l.startswith("EXEC ")}
print("\n".join(sorted({"coreutils_" + min(prov[e], key=len) for e in ex if e in prov})))
