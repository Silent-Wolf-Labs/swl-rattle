#!/usr/bin/env python3
"""advisories.py SBOM: looks up each crate of a CycloneDX SBOM at osv.dev, and prints JSON.

OSV carries RustSec's advisories, which Trivy's database can lack.
"""
import json, sys, urllib.request

def ask(url, body=None):
    request = urllib.request.Request(url, json.dumps(body).encode() if body else None, {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=30) as answer:
        return json.load(answer)

bom = json.load(open(sys.argv[1]))
crates = [it for it in bom["components"] if it["purl"].startswith("pkg:cargo/")]
if not crates:
    sys.exit("error: the SBOM has no crates")
queries = [{"package": {"ecosystem": "crates.io", "name": it["name"]}, "version": it["version"]} for it in crates]
results = ask("https://api.osv.dev/v1/querybatch", {"queries": queries})["results"]
assert len(results) == len(crates)
found = []
for crate, result in zip(crates, results):
    for it in result.get("vulns", []):
        entry = ask("https://api.osv.dev/v1/vulns/" + it["id"])
        fixed = [e["fixed"] for a in entry["affected"] for r in a.get("ranges", []) for e in r["events"] if "fixed" in e]
        found.append({"id": it["id"], "aliases": entry.get("aliases", []), "crate": crate["name"], "version": crate["version"],
                      "summary": entry.get("summary", ""), "fixed": fixed, "withdrawn": entry.get("withdrawn")})
print(json.dumps({"crates_checked": len(crates), "findings": found}, indent=2))
