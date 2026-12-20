#!/usr/bin/env python3
"""check-scan.py SECURITY: fails on a finding in scan.sh's reports that a release may not have.

These are an advisory that docs/SECURITY-FINDINGS.md doesn't explain, a secret in the image,
and a high or critical vulnerability in the image that has a fix.
"""
import json, sys
from pathlib import Path

security = Path(sys.argv[1])
explained = (Path(__file__).parent.parent / "docs/SECURITY-FINDINGS.md").read_text()
compiler = json.loads((security / "compiler-advisories.json").read_text())
image = json.loads((security / "image-trivy.json").read_text()).get("Results")
if not compiler["crates_checked"] or not image:
    sys.exit("error: a scan looked at nothing")
wrong = [f"{it['id']} in {it['crate']} isn't explained" for it in compiler["findings"]
         if not it["withdrawn"] and it["id"] not in explained]
for result in image:
    wrong += [f"a secret in {result['Target']}" for _ in result.get("Secrets") or []]
    wrong += [f"{it['VulnerabilityID']} in {it['PkgName']} is fixed in {it['FixedVersion']}"
              for it in result.get("Vulnerabilities") or []
              if it.get("FixedVersion") and it["Severity"] in ("HIGH", "CRITICAL")]
if wrong:
    sys.exit("\n".join(["error: these stop the release:", *sorted(set(wrong))]))
print("PASS the scans found nothing that stops a release")
