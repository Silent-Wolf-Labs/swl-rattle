#!/usr/bin/env python3
"""Checks that every crate that a Cargo workspace names is there, since Cargo and editors refuse the whole workspace
otherwise. It reads only the manifests, and doesn't need Cargo. usage: check-cargo.py WORKSPACE"""

import pathlib
import sys
import tomllib

root = pathlib.Path(sys.argv[1])
workspace = tomllib.loads((root / "Cargo.toml").read_text())["workspace"]
crates = set()
for member in workspace["members"]:
    found = [path for path in root.glob(member) if path.is_dir()]
    crates.update(found or [root / member])
crates.update(root / entry["path"] for entry in workspace.get("dependencies", {}).values()
              if isinstance(entry, dict) and "path" in entry)
missing = sorted(str(crate.relative_to(root)) for crate in crates if not (crate / "Cargo.toml").is_file())
if missing:
    sys.exit(f"error: {root.name}/Cargo.toml names crates that aren't there: {', '.join(missing)}")
print(f"PASS all {len(crates)} crates that {root.name}/Cargo.toml names are there")
