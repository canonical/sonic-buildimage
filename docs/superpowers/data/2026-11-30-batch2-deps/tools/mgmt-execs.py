#!/usr/bin/env python3
# Rough scan of sonic-mgmt for commands tests run inside SONiC containers (`docker exec <ctr> <cmd>`).
# Usage: git -C <sonic-mgmt> grep -n "docker exec" <ref> -- '*.py' '*.yml' '*.sh' '*.j2' | mgmt-execs.py > execs.tsv
# Output: container<TAB>command<TAB>file:line ; container "?" when it is only a variable. Heuristic, not exhaustive.
import re, sys, shlex
CTRS = ["database", "swss", "syncd", "bgp", "teamd", "lldp", "snmp", "pmon", "sflow", "nat", "macsec", "dhcp_relay",
        "gnmi", "telemetry", "sysmgr", "radv", "eventd", "mgmt-framework", "iccpd", "dhcp_server", "restapi"]
OPT_ARG = {"-u", "--user", "-e", "--env", "-w", "--workdir"}
SHELLS = {"bash", "sh", "/bin/bash", "/bin/sh"}
SKIP = {"sudo", "timeout", "env", "nice", "exec", "nohup", "then", "do", "if", "else", "fi", "done", "!", "for", "while"}
def norm(tok, line):
    t = re.sub(r"\$\{?\w+\}?|\{[^}]*\}|%[sd]|\d+$", "", tok).strip("\"'")
    if t in CTRS: return t
    m = [c for c in CTRS if re.search(r"[\"']%s[\"']" % re.escape(c), line)]
    return m[0] if len(m) == 1 else "?"
def words(cmd):
    out = []
    for seg in re.split(r"\|\||&&|[|;`]|\$\(", cmd):
        ws = seg.strip().split()
        while ws and (ws[0] in SKIP or re.match(r"^\w+=", ws[0]) or re.match(r"^-?\d+[sm]?$", ws[0])): ws.pop(0)
        if ws: out.append(ws[0])
    return out
for line in sys.stdin:
    loc, _, text = line.partition(":")[2].partition(":")  # strip ref
    loc = line.split(":")[1] + ":" + line.split(":")[2]
    for m in re.finditer(r"docker exec\b(.*)", text):
        rest = m.group(1)
        toks = rest.replace("\\\"", "\"").split()
        i = 0
        while i < len(toks) and toks[i].startswith("-"):
            i += 2 if toks[i] in OPT_ARG else 1
        if i >= len(toks): continue
        ctr = norm(toks[i], text)
        rest_cmd = " ".join(toks[i + 1:])
        rest_cmd = re.split(r"[\"'](?:\s*[.,)%]|\s*$)", rest_cmd)[0] if not rest_cmd.split()[:1] or rest_cmd.split()[0] not in SHELLS else rest_cmd
        ws = rest_cmd.split()
        if ws and ws[0] in SHELLS and len(ws) > 1 and ws[1] in ("-c", "-ec"):
            inner = " ".join(ws[2:]).strip("\"'")
            cmds = [ws[0]] + words(inner)
        else:
            cmds = words(rest_cmd)[:1] + words(" ".join(ws[1:]))[1:] if ws else []
        for c in cmds:
            c = c.strip("\"'(){}\\")
            if re.match(r"^[A-Za-z_./][\w.+/-]*$", c) and not c.startswith("{"):
                print(f"{ctr}\t{c}\t{loc}")
