#!/usr/bin/env python3
# From an analyze.py report, list the slices whose package has evidence that survives dropping some consumers
# (e.g. socat, orchagent, libdashapi). Prints "<slice>\t<package>\t<why>"; NO-SDF rows print the package with "NO-SDF".
# Usage: pick-slices.py <report.md> [--drop REGEX]   Needs: python3. Review the output; it is a starting list.
import re, sys, argparse
ap = argparse.ArgumentParser(); ap.add_argument("report"); ap.add_argument("--drop", default=r"^$")
a = ap.parse_args(); drop = re.compile(a.drop)
for line in open(a.report):
    if not line.startswith("| ") or line.startswith("| package") or line.startswith("|---"): continue
    cols = [c.strip() for c in line.strip().strip("|").split("|")]
    if len(cols) < 4: continue
    pkg, ev, plat, slices = cols[:4]
    ev = re.sub(r"^\d+: ", "", ev)
    why = None
    for item in ev.split("; "):
        if item.startswith("trace "): why = item; break
        m = re.match(r"ELF-needed (\S+) by (\S+)", item)
        if m:
            users = [u for u in m.group(2).split(",") if not drop.search(u)]
            if users: why = f"{m.group(1)} <- {users[0]}"; break
    if why:
        for s in (slices.split() if slices != "NO-SDF" else ["NO-SDF"]): print(f"{s}\t{pkg}\t{why}")
