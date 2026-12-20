#!/usr/bin/env bash
# scan.sh [DIST]: builds the image from the archive, and writes the SBOMs and Trivy's reports beside it.
# It reports findings and doesn't fail on them; docs/SECURITY-FINDINGS.md explains each one.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
dist=$(realpath "${1:-$repo/dist}") version=$(< "$repo/VERSION")
trivy=docker.io/aquasec/trivy@sha256:2549d88efbca87517ad102cbd43e741624b5ecd04cb86fa17798774f5a80844c
name=rattle-toolchain-v$version-linux-x86_64-avx2
out=$dist/security
mkdir -p "$out" "$work/trivy"
unpacked=$(mktemp -d)
trap 'rm -rf "$unpacked"' EXIT
tar -xzf "$dist/$name.tar.gz" -C "$unpacked"
python3 "$repo/scripts/sbom.py" "$unpacked/$name" > "$out/compiler.cdx.json"
"$repo/scripts/advisories.py" "$out/compiler.cdx.json" > "$out/compiler-advisories.json"

podman build --quiet --target toolchain --build-arg "VERSION=$version" --tag "localhost/rattle-toolchain:$version" \
  --label "org.opencontainers.image.source=https://github.com/Silent-Wolf-Labs/rattle-toolchain" \
  --label "org.opencontainers.image.description=An unofficial build of Anthropic's Rattle" \
  --label "org.opencontainers.image.version=$version" --label "org.opencontainers.image.revision=$(git -C "$repo" rev-parse HEAD)" \
  --file "$repo/container/Containerfile" "$dist" > "$out/image-id"
podman save --quiet --output "$unpacked/image.tar" "localhost/rattle-toolchain:$version"

scan() { podman run --rm --volume "$unpacked:/in:ro" --volume "$out:/out" --volume "$work/trivy:/root/.cache" "$trivy" --quiet "$@"; }
scan image --input /in/image.tar --scanners vuln,secret --format json --output /out/image-trivy.json
scan image --input /in/image.tar --format cyclonedx --output /out/image.cdx.json
python3 - "$out" <<'P'
import collections, json, sys
out = sys.argv[1]
for it in json.load(open(f"{out}/compiler-advisories.json"))["findings"]:
    print("compiler", it["id"], it["crate"], it["version"], "|", it["summary"])
counts = collections.Counter()
for result in json.load(open(f"{out}/image-trivy.json")).get("Results") or []:
    for it in result.get("Vulnerabilities") or []:
        group = "kernel headers" if it["PkgName"] == "linux-libc-dev" else "other"
        counts[it["Severity"], group, "fixable" if it.get("FixedVersion") else "no fix yet"] += 1
        if group == "other" and (it.get("FixedVersion") or it["Severity"] in ("HIGH", "CRITICAL")):
            print("image", it["Severity"], it["VulnerabilityID"], it["PkgName"], it.get("FixedVersion", "no fix yet"))
    for it in result.get("Secrets") or []:
        print("image SECRET", it["RuleID"], result["Target"])
for key, count in sorted(counts.items()):
    print("image", count, *key)
P
