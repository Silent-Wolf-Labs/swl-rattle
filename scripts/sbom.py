#!/usr/bin/env python3
"""sbom.py PACKAGE: prints a CycloneDX SBOM of what is linked into the compiler and antt.

Neither has a dependency list inside it, so this reads the table that upstream's
notices.sh makes from Cargo's graph and from the Rust standard library's own files. package.sh checks that antt names no other crate.
"""
import json, re, sys
from pathlib import Path

package = Path(sys.argv[1])
manifest = json.loads((package / "build-manifest.json").read_text())
readme = (package / "notices/README.md").read_text()
crates = re.findall(r"^\| ([a-z0-9_-]+) \| ([0-9][^ ]*) \| (.+) \|$", readme, re.M)
folders = {it.name for it in (package / "notices/crates").iterdir()}
if not crates or {f"{n}-{v}" for n, v, _ in crates} != folders:
    sys.exit("error: the notices' table and folders name different crates")
rust = re.search(r"standard library of rustc (\S+) ", readme)[1]
musl = re.search(r"that of (\S+), which is linked", readme)[1]
revision = manifest["upstream_revision"]

def part(name, version, license, purl, **more):
    return {"type": "library", "bom-ref": purl, "name": name, "version": version, "purl": purl,
            "licenses": [{"expression": license.replace("MIT/Apache-2.0", "MIT OR Apache-2.0")}], **more}

parts = [
    part("antt-crates", revision, "Apache-2.0", f"pkg:github/anthropics/rattle@{revision}#antt"),
    part("rust-std", rust, "MIT OR Apache-2.0", f"pkg:generic/rust-std@{rust}"),
    part("musl", musl, "MIT", f"pkg:generic/musl@{musl}"),
] + [part(n, v, l, f"pkg:cargo/{n}@{v}") for n, v, l in crates]
root = f"pkg:github/anthropics/rattle@{revision}"
antt = f"pkg:github/anthropics/rattle@{revision}#antt/crates/antt"
linked = [it["bom-ref"] for it in parts]
print(json.dumps({
    "bomFormat": "CycloneDX", "specVersion": "1.6", "version": 1,
    "metadata": {"component": {
        "type": "application", "bom-ref": root, "name": "rattle", "version": revision, "purl": root,
        "hashes": [{"alg": "SHA-256", "content": manifest["compiler_sha256"]}]}},
    "components": [{
        "type": "application", "bom-ref": antt, "name": "antt", "version": revision, "purl": antt,
        "hashes": [{"alg": "SHA-256", "content": manifest["antt_sha256"]}]}] + parts,
    "dependencies": [{"ref": root, "dependsOn": linked}, {"ref": antt, "dependsOn": linked}],
}, indent=2))
