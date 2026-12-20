#!/usr/bin/env bash
# check-package.sh DIST: checks the files in DIST against release/SHA256SUMS, and the archive's contents against upstream.
# It fetches the pinned commit itself. Only the two programs and the licenses can't be compared with a source file.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
dist=$(realpath "$1") version=$(< "$repo/VERSION")
name=swl-rattle-v$version-linux-x86_64-avx2
(cd "$dist" && sha256sum --check --strict --quiet "$repo/release/SHA256SUMS")
echo "PASS the files have the committed checksums"

temporary=$(mktemp -d)
trap 'rm -rf "${temporary:?}"' EXIT
git -C "$temporary" init -q upstream
git -C "$temporary/upstream" fetch -q --depth 1 https://github.com/anthropics/rattle.git "$revision"
git -C "$temporary/upstream" -c advice.detachedHead=false checkout -q --detach FETCH_HEAD
[ "$(git -C "$temporary/upstream" rev-parse HEAD)" = "$revision" ]

expected=$temporary/expected package=$temporary/package/$name
mkdir "$expected" "$temporary/package"
"$repo/scripts/list-package-files.sh" "$temporary/upstream" > "$temporary/files"
tar -C "$temporary/upstream" --null -T "$temporary/files" -cf - | tar -x -C "$expected"
cp "$repo/docs/INSTALL.md" "$expected/INSTALL.md"
tar -xzf "$dist/$name.tar.gz" -C "$temporary/package"
[ "$(ls -A "$temporary/package")" = "$name" ]
(cd "$package" && sha256sum --check --strict --quiet SHA256SUMS)
cmp "$package/build-manifest.json" "$dist/build-manifest.json"
python3 - "$package" "$revision" "$version" "$dist/swl-rattle-proof-results-v$version.tar.gz" <<'P'
import hashlib, json, sys
package, revision, version, proofs = sys.argv[1:]
digest = lambda path: hashlib.file_digest(open(path, "rb"), "sha256").hexdigest()
manifest = json.load(open(f"{package}/build-manifest.json"))
expected = {"upstream_revision": revision, "version": version, "official": False, "upstream_files_modified": [],
            "compiler_sha256": digest(f"{package}/rattle/build/rattle"), "antt_sha256": digest(f"{package}/bin/antt"),
            "proof_results_sha256": digest(proofs)}
wrong = [key for key, value in expected.items() if manifest.get(key) != value]
if wrong: sys.exit(f"error: build-manifest.json is wrong about {wrong}")
P
echo "PASS the manifest describes these files"
"$repo/scripts/check-cargo.py" "$package/antt"

# What is left out here is all that the package adds, so anything else that differs is an error.
[ "$(cd "$package" && find rattle/build bin -type f | LC_ALL=C sort | xargs)" = "bin/antt rattle/build/rattle" ]
rm -r "${package:?}"/{rattle/build,bin,notices,build-manifest.json,SHA256SUMS}
diff -r --no-dereference "$expected" "$package"
echo "PASS every other file is upstream's at $revision, or our install guide"
