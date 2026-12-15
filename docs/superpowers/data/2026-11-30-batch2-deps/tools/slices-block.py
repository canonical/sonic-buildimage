#!/usr/bin/env python3
# Print the `slices-interim` part and the matching commented-out `ubuntu-slices` part for a chiselled rock recipe, and list
# which packages in the cut are not on upstream ubuntu-26.04 yet (they must be named, with their PR, in the INTERIM comment).
# Usage: slices-block.py <slices.txt> <pkg=PR#>...   env CR_MAIN (chisel-releases checkout with origin/ubuntu-26.04).
import os, subprocess, sys
lst = sorted({l.strip() for l in open(sys.argv[1]) if l.strip() and not l.startswith("#")})
prs = dict(a.split("=", 1) for a in sys.argv[2:])
cr = os.environ.get("CR_MAIN", os.path.expanduser("~/repos/chisel-releases"))
import yaml
def upstream(pkg, sl):
    r = subprocess.run(["git", "-C", cr, "show", f"origin/ubuntu-26.04:slices/{pkg}.yaml"], capture_output=True, text=True)
    return r.returncode == 0 and sl in (yaml.safe_load(r.stdout).get("slices") or {})
pend = {}
for s in lst:
    pkg, sl = s.split("_", 1)
    if not upstream(pkg, sl): pend.setdefault(pkg if upstream(pkg, "copyright") is False else s, []).append(sl)
miss = [p for p in pend if p not in prs]
if miss: sys.exit(f"no PR given for non-upstream packages: {' '.join(miss)}")
# group packages by PR for the comment
by = {}
for p in pend: by.setdefault(prs[p], []).append(p)
w = max(len(", ".join(v)) for v in by.values()) + 2 if by else 0
out = ["  # INTERIM: Ubuntu slices are cut from jy5275/chisel-releases@sonic-26.04",
       "  # (upstream ubuntu-26.04 + pending PRs) because these slices are not upstream yet:"]
for pr, pk in sorted(by.items(), key=lambda kv: int(kv[0])):
    out.append(f"  #   {', '.join(pk):<{w}}<- canonical/chisel-releases#{pr}")
out += ["  # Once ALL PRs above are merged into canonical/chisel-releases ubuntu-26.04:",
        "  #   1. delete this `slices-interim` part",
        "  #   2. uncomment the `ubuntu-slices` part below (same slice list)",
        "  #   3. drop `slices-interim` from any `after:` list",
        "  slices-interim:", "    plugin: nil", "    source: https://github.com/jy5275/chisel-releases.git",
        "    source-type: git", "    source-branch: sonic-26.04", "    source-depth: 1", "    override-build: |",
        "      chisel cut --release ./ --root ${CRAFT_PART_INSTALL} \\"]
out += [f"        {s}" + (" \\" if i < len(lst) - 1 else "") for i, s in enumerate(lst)]
out += ["    stage:", "      # install-python ships the sitecustomize.py that adds its site-packages",
        "      - -usr/lib/python3.14/sitecustomize.py", "      - -etc/rsyslog.d/50-default.conf", "",
        "  # ubuntu-slices:", "  #   plugin: nil", "  #   stage-slices:"]
out += [f"  #     - {s}" for s in lst]
out += ["  #   stage:", "  #     - -etc/rsyslog.d/50-default.conf"]
print("\n".join(out))
