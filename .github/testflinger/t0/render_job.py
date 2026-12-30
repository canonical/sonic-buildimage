#!/usr/bin/env python3
"""Render job.yaml.in into a Testflinger job file on stdout."""
import argparse
import json
import re
import string
import sys
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent / "agent" / "job.yaml.in"


def render(sha12, gh_run, repo, artifact_id, artifact_digest, scope, secret, arch="amd64"):
    queues = {"amd64": "sonic-ci", "arm64": "sonic-ci-arm"}
    if arch not in queues:
        raise ValueError("invalid arch")
    checks = [(re.fullmatch(r"[0-9a-f]{12}", sha12), "sha12"), (re.fullmatch(r"\d+", gh_run), "gh-run"),
              (re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo), "repo"),
              (re.fullmatch(r"\d+", artifact_id), "artifact-id"),
              (re.fullmatch(r"sha256:[0-9a-f]{64}", artifact_digest), "artifact-digest"),
              (scope in ("full", "smoke"), "scope"), (re.fullmatch(r"[A-Za-z0-9_./-]+", secret), "secret")]
    for ok, name in checks:
        if not ok:
            raise ValueError("invalid --%s" % name)
    return string.Template(TEMPLATE.read_text()).substitute(
        SHA12=sha12, GH_RUN=gh_run, REPO=repo, ARTIFACT_ID=artifact_id, ARTIFACT_DIGEST=artifact_digest,
        SCOPE=scope, SECRET=secret, ARCH=arch, QUEUE=queues[arch])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ctx", required=True, help="the JSON from resolve.sh: sha12, art, art_digest and scope")
    for opt in ("--gh-run", "--repo", "--secret"):
        parser.add_argument(opt, required=True)
    a = parser.parse_args(argv)
    ctx = json.loads(a.ctx)
    sys.stdout.write(render(ctx["sha12"], a.gh_run, a.repo, ctx["art"], ctx["art_digest"], ctx["scope"], a.secret,
                            ctx.get("arch", "amd64")))


if __name__ == "__main__":
    main()
