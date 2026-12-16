#!/usr/bin/env python3
"""Render job.yaml.in into a Testflinger job file on stdout."""
import argparse
import json
import re
import string
import sys
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent / "agent" / "job.yaml.in"
QUEUES = {"amd64": "sonic-ci", "arm64": "sonic-ci-arm"}


def render(sha12, gh_run, repo, artifact_id, artifact_digest, scope, secret, arch="amd64",
           mgmt_tag="", ptf_tag=""):
    checks = [(re.fullmatch(r"[0-9a-f]{12}", sha12), "sha12"), (re.fullmatch(r"\d+", gh_run), "gh-run"),
              (re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo), "repo"),
              (re.fullmatch(r"\d+", artifact_id), "artifact-id"),
              (re.fullmatch(r"sha256:[0-9a-f]{64}", artifact_digest), "artifact-digest"),
              (scope in ("full", "smoke"), "scope"), (re.fullmatch(r"[A-Za-z0-9_./-]+", secret), "secret"),
              (arch in QUEUES, "arch")]
    if arch == "arm64" or mgmt_tag or ptf_tag:
        checks.extend([
            (re.fullmatch(r"arm64-[0-9a-f]{12}", mgmt_tag), "mgmt-tag"),
            (re.fullmatch(r"arm64-[0-9a-f]{12}", ptf_tag), "ptf-tag"),
        ])
    for ok, name in checks:
        if not ok:
            raise ValueError("invalid --%s" % name)
    return string.Template(TEMPLATE.read_text()).substitute(
        QUEUE=QUEUES[arch], ARCH=arch, SHA12=sha12, GH_RUN=gh_run, REPO=repo, ARTIFACT_ID=artifact_id,
        ARTIFACT_DIGEST=artifact_digest, MGMT_TAG=mgmt_tag, PTF_TAG=ptf_tag, SCOPE=scope, SECRET=secret)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ctx", required=True, help="the JSON from resolve.sh: sha12, art, art_digest, scope and arch")
    for opt in ("--gh-run", "--repo", "--secret"):
        parser.add_argument(opt, required=True)
    a = parser.parse_args(argv)
    ctx = json.loads(a.ctx)
    sys.stdout.write(render(ctx["sha12"], a.gh_run, a.repo, ctx["art"], ctx["art_digest"], ctx["scope"], a.secret,
                            ctx.get("arch", "amd64"), ctx.get("mgmt_tag", ""), ctx.get("ptf_tag", "")))


if __name__ == "__main__":
    main()
