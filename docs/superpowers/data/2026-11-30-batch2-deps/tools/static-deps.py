#!/usr/bin/env python3
# Static estimate of which Ubuntu archive packages a container rootfs really needs, and which of them lack a chisel SDF.
# Usage: static-deps.py <rootfs dir> <rockcraft.yaml> > report.txt   (env: CONTENTS_DIR, PACKAGES_GLOB, CHISEL_RELEASE, CHISEL_REFS)
# Needs: readelf, PyYAML, resolute Contents-amd64.gz files and Packages indexes, a chisel-releases checkout with the refs fetched.
import glob, gzip, os, re, subprocess, sys, collections, json
import yaml

CONTENTS_DIR = os.environ.get("CONTENTS_DIR", os.path.expanduser("~/.cache/rockdeps/contents"))
PACKAGES_GLOB = os.environ.get("PACKAGES_GLOB", os.path.expanduser("~/.cache/rockdeps/packages/P-*"))
CHISEL = os.environ.get("CHISEL_RELEASE", os.path.expanduser("~/repos/chisel-releases"))
# "label=ref" pairs, first match wins; labels other than up/integ count as "not yet available"
REFS = os.environ.get("CHISEL_REFS", "up=origin/ubuntu-26.04 integ=fork/sonic-26.04").split()
IGNORE_EXEC = {"[", "test", "true", "false", "echo", "printf", "kill", "pwd"}  # also shell builtins: weak evidence
LIBDIRS = ["/usr/lib/x86_64-linux-gnu", "/lib/x86_64-linux-gnu", "/usr/lib", "/lib", "/usr/local/lib", "/usr/lib64", "/lib64"]

root, recipe = sys.argv[1].rstrip("/"), sys.argv[2]

def alias(p):
    out = {p}
    for s, f in (("/lib64/", "/usr/lib64/"), ("/lib/", "/usr/lib/"), ("/bin/", "/usr/bin/"), ("/sbin/", "/usr/sbin/")):
        if p.startswith(s): out.add(f + p[len(s):])
        elif p.startswith(f): out.add(s + p[len(f):])
    return out

# --- rootfs files
files = []
for d, dirs, fs in os.walk(root):
    rel = d[len(root):] or "/"
    if rel.startswith(("/proc", "/sys", "/dev")): continue
    for f in fs: files.append(os.path.join(rel, f))
want = set()
for p in files: want |= alias(p)

# --- packages index, candidates = dpkg status + Depends closure of stage-packages
pk, prov = {}, collections.defaultdict(list)
for f in glob.glob(PACKAGES_GLOB):
    for st in open(f).read().split("\n\n"):
        d = dict(m.groups() for m in re.finditer(r"^([\w-]+): (.*)$", st, re.M))
        if "Package" in d:
            pk[d["Package"]] = d
            for x in d.get("Provides", "").split(","):
                x = x.strip().split(" ")[0]
                if x: prov[x].append(d["Package"])
def deps(p):
    r = []
    for k in ("Pre-Depends", "Depends"):
        for alt in pk.get(p, {}).get(k, "").split(","):
            names = [a.strip().split(" ")[0].split(":")[0] for a in alt.split("|") if a.strip()]
            if not names: continue
            c = names[0]
            if c not in pk and prov.get(c): c = prov[c][0]
            r.append(c)
    return r
rc = yaml.safe_load(open(recipe))
stage = sorted({x for p in rc["parts"].values() for x in (p.get("stage-packages") or [])})
status = set(re.findall(r"^Package: (\S+)", open(root + "/var/lib/dpkg/status").read(), re.M)) if os.path.exists(root + "/var/lib/dpkg/status") else set()
cand, todo = set(status), list(stage)
while todo:
    p = todo.pop()
    if p in cand: continue
    cand.add(p); todo += deps(p)

# --- Contents: owner of each rootfs path, restricted to candidate packages
owner = {}
for f in sorted(glob.glob(CONTENTS_DIR + "/*Contents-amd64.gz")):
    with gzip.open(f, "rt", errors="replace") as fh:
        for line in fh:
            path, _, locs = line.rstrip("\n").rpartition(" ")
            path = "/" + path.strip()
            if path not in want: continue
            ps = {l.split("/")[-1] for l in locs.split(",")} & cand
            if ps: owner.setdefault(path, set()).update(ps)
def own(p):
    for a in alias(p):
        if a in owner: return owner[a]
    return None
nonarchive = [p for p in files if own(p) is None]

# --- ELF closure
def is_elf(p):
    try:
        with open(root + p, "rb") as fh: return fh.read(4) == b"\x7fELF"
    except OSError: return False
def realp(p):  # resolve symlinks inside rootfs
    for _ in range(40):
        h = root + p
        if not os.path.islink(h): return p
        t = os.readlink(h)
        p = os.path.normpath(t if t.startswith("/") else os.path.join(os.path.dirname(p), t))
    return p
_dyn = {}
def dyn(p):
    if p not in _dyn:
        out = subprocess.run(["readelf", "-dW", root + p], capture_output=True, text=True).stdout
        need = re.findall(r"\(NEEDED\).*\[(.+?)\]", out)
        rp = [x for m in re.findall(r"\((?:RUNPATH|RPATH)\).*\[(.+?)\]", out) for x in m.split(":")]
        _dyn[p] = (need, [r.replace("$ORIGIN", os.path.dirname(p)) for r in rp])
    return _dyn[p]
def resolve(lib, p):
    for d in dyn(p)[1] + LIBDIRS:
        c = os.path.normpath(d + "/" + lib)
        if os.path.lexists(root + c): return c
    return None
evid = collections.defaultdict(set)  # pkg -> evidence strings
missing_libs = collections.defaultdict(set)
seen = set()
def walk(p, why):
    p = realp(p)
    if p in seen or not is_elf(p): return
    seen.add(p)
    for lib in dyn(p)[0]:
        r = resolve(lib, p)
        if not r: missing_libs[lib].add(p); continue
        o = own(r) or own(realp(r))
        if o:
            for x in o: evid[x].add(f"{lib} <- {why}")
        walk(r, why)

# roots: non-archive executables/extension modules that a script, config or service names; tokens come from
# non-archive text files (scripts, templates, configs, python) plus the recipe's pebble services
tokens, imports = set(), set()
for p in nonarchive + ["/rockcraft.yaml"]:
    h = root + p
    try:
        if os.path.getsize(h) > 4_000_000 or is_elf(p): continue
        s = open(h, errors="ignore").read()
    except OSError: continue
    if "\0" in s[:2048]: continue
    tokens |= set(re.findall(r"[\w.+-]+", s))
    tokens |= {os.path.basename(x) for x in re.findall(r"/[\w./+-]+", s)}
    if p.endswith(".py") or s.startswith("#!/usr/bin/env python") or s.startswith("#!/usr/bin/python"):
        imports |= set(re.findall(r"^\s*(?:from|import)\s+([\w]+)", s, re.M))
roots = []
for p in nonarchive:
    if not is_elf(p): continue
    b = os.path.basename(p)
    m = re.match(r"/usr/(?:local/)?lib/python3(?:\.\d+)?/(?:dist|site)-packages/([\w]+)", p)
    if m and m.group(1) in imports: roots.append(p)
    elif re.search(r"/s?bin/", p) and b in tokens: roots.append(p)
for p in roots: walk(p, p)
stagecl, todo = set(), list(stage)   # exec/import evidence only for packages the recipe brings in, not the ubuntu base
while todo:
    q = todo.pop()
    if q in stagecl: continue
    stagecl.add(q); todo += deps(q)
for path, ps in owner.items():
    if not re.search(r"/s?bin/[^/]+$", path): continue
    b = os.path.basename(path)
    ps = ps & stagecl
    if not ps or b in IGNORE_EXEC or b not in tokens: continue
    for x in ps: evid[x].add(f"exec {b}")
    walk(path, path)
for path, ps in owner.items():
    m = re.match(r"/usr/lib/python3(?:\.\d+)?/(?:dist|site)-packages/([\w]+)(?:/|\.py|\..*\.so)", path)
    if m and m.group(1) in imports:
        for x in ps & stagecl: evid[x].add(f"import {m.group(1)}")
        for f in files:
            if f.startswith(path.rsplit("/", 1)[0]) and f.endswith(".so"): walk(f, f)
direct = collections.defaultdict(set)  # lib pkg -> ELFs that NEED it directly (for review of high-leverage libs)
for p in seen:
    for lib in dyn(p)[0]:
        r = resolve(lib, p)
        for x in (own(r) or own(realp(r)) or set()) if r else set(): direct[x].add(p)
base_only = set(evid) - stagecl   # ubuntu base packages reached only through ELF closure
# --- SDF availability
def sdfs(ref):
    out = subprocess.run(["git", "-C", CHISEL, "ls-tree", "--name-only", ref, "slices/"], capture_output=True, text=True).stdout.split()
    return {x[7:-5] for x in out}
tiers = [(l, sdfs(r)) for l, r in (x.split("=", 1) for x in REFS)]
def tier(p): return next((l for l, s in tiers if p in s), None)
need = {}
def needwalk(p, via):
    if p in need: return
    t = tier(p)
    if t in ("up", "integ"): return
    need[p] = (t or "NEW", via)
    for q in deps(p):
        if q not in ("adduser", "debconf", "udev"): needwalk(q, p)  # maintainer-script-only deps
for p in sorted(set(evid) & stagecl): needwalk(p, "-")

print(f"# {root}  ({len(files)} files, {len(nonarchive)} non-archive)")
print("## stage-packages")
for p in stage:
    e = sorted(evid.get(p, []))
    print(f"  {'KEEP' if e else 'NO-EVIDENCE'} {p}: " + "; ".join(e[:3]) + (f" (+{len(e)-3})" if len(e) > 3 else ""))
print("## evidenced packages not in stage-packages (from the recipe's Depends closure)")
for p in sorted((set(evid) & stagecl) - set(stage)): print(f"  {p}: " + "; ".join(sorted(evid[p])[:2]))
print("## ubuntu-base packages reached via ELF closure: " + " ".join(sorted(base_only)))
print("## direct consumers of evidenced libs (non-archive ELFs only)")
for x in sorted(set(evid) & stagecl):
    c = sorted(q for q in direct.get(x, ()) if own(q) is None)
    if c: print(f"  {x}: " + ", ".join(c[:6]) + (f" (+{len(c)-6})" if len(c) > 6 else ""))
print("## SDF needed (tier, via)")
for p, (t, v) in need.items(): print(f"  {p} [{t}] via {v}: " + "; ".join(sorted(evid.get(p, []))[:2]))
print("## unresolved NEEDED")
for l, ps in sorted(missing_libs.items()): print(f"  {l}: " + ", ".join(sorted(ps)[:3]))
json.dump({"roots": sorted(roots), "stage": stage, "evid": {k: sorted(v) for k, v in evid.items()}, "need": need}, open(os.environ.get("JSON_OUT", "/dev/null"), "w"), indent=1)
