#!/usr/bin/env python3
# Static checks of a batch-2A/2B chiselled rockcraft.yaml (plan Task 7-11 / 2B Task 7 Step 2). Prints one FAIL line per problem.
# Usage: recipe-check.py <rockcraft.yaml> [--swss] [--team-filter] [--users a,b]   exit 1 on any FAIL. Needs: PyYAML.
# --users: the service users the recipe must create (useradd -R ${CRAFT_PRIME}); any other useradd fails.
# --groups: the groups the recipe must create (default: one per --users entry); e.g. fpm-frr's frr,frrvty.
# --allow-socat: the rock has a socat consumer (syncd-brcm's bcmsh), so extracting the socat deb is expected.
# --allow-dashapi: docker-orchagent, where orchagent links libdashapi (design 6.2: no filtering there).
import re, sys, yaml
path = sys.argv[1]; swss = "--swss" in sys.argv; team = "--team-filter" in sys.argv
users = set(sys.argv[sys.argv.index("--users") + 1].split(",")) - {""} if "--users" in sys.argv else set()
want_groups = set(sys.argv[sys.argv.index("--groups") + 1].split(",")) - {""} if "--groups" in sys.argv else users
text = open(path).read(); y = yaml.safe_load(text); fails = []
def fail(m): fails.append(m)
if y.get("base") != "bare": fail(f"base is {y.get('base')}, not bare")
parts = y.get("parts", {})
for n, p in parts.items():
    if "overlay-script" in p: fail(f"part {n} has overlay-script")
    if p.get("stage-packages"): fail(f"part {n} has stage-packages")
si = parts.get("slices-interim", {}).get("override-build", "")
cut = {t for t in re.sub(r"\\\n", " ", si).split() if re.match(r"^[a-z0-9.+-]+_[a-z0-9-]+$", t)}
if not cut: fail("slices-interim has no chisel cut list")
m = re.search(r"#   stage-slices:\n((?:  #     - .*\n)+)", text)
com = set(re.findall(r"  #     - (\S+)", m.group(1))) if m else set()
if cut != com: fail(f"cut list != commented ubuntu-slices: only-cut={sorted(cut-com)} only-comment={sorted(com-cut)}")
banned = "|".join(b for b, flag in (("libdashapi", "--allow-dashapi"), ("socat", "--allow-socat")) if flag not in sys.argv) or "^$"
if re.search(rf"(?m)^\s*dpkg -x \S*({banned})_", text): fail("libdashapi or socat still extracted")
if re.search(r"(?m)^\s*(useradd|groupadd)\b.*\bsyslog\b", text): fail("syslog user still created")
made = set(re.findall(r"(?m)^\s*useradd -R \$\{CRAFT_PRIME\}.* (\S+)\s*$", text))
groups = set(re.findall(r"(?m)^\s*groupadd -R \$\{CRAFT_PRIME\}.* (\S+)\s*$", text))
if made != users: fail(f"users created {sorted(made)} != expected {sorted(users)}")
if made - groups: fail(f"users without a groupadd: {sorted(made - groups)}")
if groups != want_groups: fail(f"groups created {sorted(groups)} != expected {sorted(want_groups)}")
for u in made:
    if not re.search(rf"useradd -R \$\{{CRAFT_PRIME\}}.* -u \d+ .*-g \d+ .*{re.escape(u)}\s*$", text, re.M): fail(f"{u}: uid/gid not pinned")
if made and "rm -f etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/.pwd.lock" not in text: fail("shadow backups not removed")
if "_daemon_" in made: fail("_daemon_ created by hand (conflicts with a future run-user: _daemon_)")
prime = parts.get("sonic-debs", {}).get("prime", []) or []
if swss and "-usr/bin/orchagent" not in prime: fail("sonic-debs prime does not filter usr/bin/orchagent")
if team and not {"-usr/bin/teamsyncd", "-usr/bin/tlm_teamd"} <= set(prime): fail("teamsyncd/tlm_teamd not filtered")
if "python3-venv" in text: fail("python3-venv still referenced")
for u in made:
    if len(re.findall(rf"(?m)^\s*useradd -R .* {re.escape(u)}\s*$", text)) != 1: fail(f"{u} created more than once")
for f in fails: print("FAIL", f)
print("PASS" if not fails else f"{len(fails)} FAIL"); sys.exit(1 if fails else 0)
