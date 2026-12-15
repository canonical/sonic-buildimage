import io
import json
import subprocess
from contextlib import redirect_stdout

import pytest
import yaml

import render_job

ARGS = dict(sha12="0123456789ab", gh_run="42", repo="canonical/sonic-buildimage", artifact_id="14400660343",
            artifact_digest="sha256:" + "a" * 64, scope="smoke", secret="sonic-buildimage/run-42-1")


def test_render_gives_a_valid_job():
    job = yaml.safe_load(render_job.render(**ARGS))
    assert job["job_queue"] == "sonic-ci"
    assert job["global_timeout"] == 43200 and job["output_timeout"] == 7200
    assert job["provision_data"] == {"distro": "resolute"}
    assert job["test_data"]["secrets"] == {"GH_TOKEN": "sonic-buildimage/run-42-1"}
    assert job["test_data"]["attachments"] == [{"local": "t0-harness.tar.gz"}]
    assert "sha:0123456789ab" in job["tags"] and "gh-run:42" in job["tags"] and "arch:amd64" in job["tags"]
    cmds = job["test_data"]["test_cmds"]
    for part in ("ARCH='amd64'", "SCOPE='smoke'", "REPO='canonical/sonic-buildimage'", "ARTIFACT_ID='14400660343'",
                 "ARTIFACT_DIGEST='sha256:" + "a" * 64 + "'"):
        assert part in cmds
    subprocess.run(["bash", "-n"], input=cmds, text=True, check=True)


def test_render_arm64_selects_arm_queue():
    job = yaml.safe_load(render_job.render(
        **ARGS, arch="arm64", mgmt_tag="arm64-0123456789ab", ptf_tag="arm64-fedcba987654"))
    assert job["job_queue"] == "sonic-ci-arm"
    assert "arch:arm64" in job["tags"]
    cmds = job["test_data"]["test_cmds"]
    for part in ("ARCH='arm64'", "MGMT_TAG='arm64-0123456789ab'", "PTF_TAG='arm64-fedcba987654'"):
        assert part in cmds
    subprocess.run(["bash", "-n"], input=cmds, text=True, check=True)


def test_render_arm64_requires_image_tags():
    with pytest.raises(ValueError):
        render_job.render(**ARGS, arch="arm64")


@pytest.mark.parametrize("field,value", [("scope", "all"), ("sha12", "XYZ"), ("gh_run", "12a"),
                                         ("repo", "canonical"), ("repo", "a/b c"), ("artifact_id", "x1"),
                                         ("artifact_digest", "f" * 64), ("artifact_digest", "sha256:abc"),
                                         ("secret", "a b"), ("secret", "x'y"), ("arch", "riscv64"),
                                         ("mgmt_tag", "bad"), ("ptf_tag", "arm64-short")])
def test_render_rejects_bad_values(field, value):
    with pytest.raises(ValueError):
        render_job.render(**dict(ARGS, **{field: value}))


def test_main_takes_the_build_from_the_resolve_json():
    ctx = {"run_id": "7", "sha": "0123456789ab" + "c" * 28, "sha12": "0123456789ab", "ref": "x", "scope": "smoke",
           "pr": "", "art": "14400660343", "art_digest": "sha256:" + "a" * 64}
    out = io.StringIO()
    with redirect_stdout(out):
        render_job.main(["--ctx", json.dumps(ctx), "--gh-run", "42", "--repo", "canonical/sonic-buildimage",
                         "--secret", "sonic-buildimage/run-42-1"])
    assert out.getvalue() == render_job.render(**ARGS)


def test_main_passes_arch_from_resolve_json():
    ctx = {"arch": "arm64", "run_id": "7", "sha": "0123456789ab" + "c" * 28, "sha12": "0123456789ab", "ref": "x",
           "scope": "smoke", "pr": "", "art": "14400660343", "art_digest": "sha256:" + "a" * 64,
           "mgmt_tag": "arm64-0123456789ab", "ptf_tag": "arm64-fedcba987654"}
    out = io.StringIO()
    with redirect_stdout(out):
        render_job.main(["--ctx", json.dumps(ctx), "--gh-run", "42", "--repo", "canonical/sonic-buildimage",
                         "--secret", "sonic-buildimage/run-42-1"])
    assert out.getvalue() == render_job.render(
        **ARGS, arch="arm64", mgmt_tag="arm64-0123456789ab", ptf_tag="arm64-fedcba987654")
