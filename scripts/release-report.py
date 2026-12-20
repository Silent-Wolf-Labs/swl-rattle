#!/usr/bin/env python3
"""release-report.py CHECKS IMAGE DIGEST: prints verification-report.json, which the release workflow signs.

CHECKS has one .txt of PASS lines for each job. The report says what was checked, and that nothing here compiled the programs.
"""
import json, os, re, subprocess, sys
from pathlib import Path

checks, image, digest = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
if not re.fullmatch("sha256:[0-9a-f]{64}", digest):
    sys.exit(f"error: {digest} is no digest")
repo = Path(__file__).resolve().parent.parent
passed = {}
for name in ["cold", "image", "package", "results"]:
    lines = (checks / f"{name}.txt").read_text().splitlines()
    passed[name] = [it[5:] for it in lines if it.startswith("PASS ")]
    if not passed[name] or any(it.startswith("FAIL ") for it in lines):
        sys.exit(f"error: the {name} checks didn't pass")
env = os.environ
print(json.dumps({
    "version": (repo / "VERSION").read_text().strip(),
    "upstream_revision": (repo / "RATTLE_REVISION").read_text().strip(),
    "distribution_commit": subprocess.check_output(["git", "-C", repo, "rev-parse", "HEAD"], text=True).strip(),
    "workflow_run": f"{env['GITHUB_SERVER_URL']}/{env['GITHUB_REPOSITORY']}/actions/runs/{env['GITHUB_RUN_ID']}",
    "statement": "This workflow checked these files. It did not compile rattle or antt, or record the proof results: "
                 "Silent Wolf Labs did that on its own machine. It did build the container image from the archive.",
    "files": {name: sha for sha, name in (it.split() for it in (repo / "release/SHA256SUMS").read_text().splitlines())},
    "image": {"name": image, "digest": digest},
    "checks": passed,
}, indent=2))
