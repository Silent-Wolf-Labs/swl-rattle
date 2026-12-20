#!/usr/bin/env bash
# Stages the files in package-files.txt with the compiler, and writes a deterministic archive to dist/.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
version=$(< "$repo/VERSION")
name=swl-rattle-v$version-linux-x86_64-avx2
out=${1:-$repo/dist}
build=$source_dir/rattle/build
for file in rattle cargo/release/antt notices/README.md checked.tar.gz; do
  [ -s "$build/$file" ] || { echo "error: $build/$file is missing" >&2; exit 1; }
done
[ "$(git -C "$source_dir" rev-parse HEAD)" = "$revision" ]
[ -z "$(git -C "$source_dir" status --porcelain)" ] || { echo "error: the upstream checkout has local changes" >&2; exit 1; }

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
root=$staging/$name
mkdir "$root"
"$repo/scripts/list-package-files.sh" "$source_dir" > "$staging/files"
tar -C "$source_dir" --null -T "$staging/files" -cf - | tar -x -C "$root"
"$repo/scripts/check-cargo.py" "$root/antt"
install -D -m 755 "$build/rattle" "$root/rattle/build/rattle"
install -D -m 755 "$build/cargo/release/antt" "$root/bin/antt"
cp -r "$build/notices" "$root/notices"
cp "$repo/docs/INSTALL.md" "$root/INSTALL.md"
# Upstream's notices are for the compiler, so every crate that antt names has to be among them.
while read -r crate; do
  [ -d "$root/notices/crates/$crate" ] || { echo "error: antt has $crate, which the notices lack" >&2; exit 1; }
done < <(grep -aoE '/[a-z0-9_-]+-[0-9]+\.[0-9]+\.[0-9]+/src/' "$root/bin/antt" | cut -d/ -f2 | sort -u)
antt=$(sha256sum < "$root/bin/antt" | cut -d' ' -f1)
compiler=$(sha256sum < "$build/rattle" | cut -d' ' -f1)
checked=$(sha256sum < "$build/checked.tar.gz" | cut -d' ' -f1)
cat > "$root/build-manifest.json" <<JSON
{
  "name": "swl-rattle",
  "version": "$version",
  "official": false,
  "target": "linux-x86_64-avx2",
  "upstream": "https://github.com/anthropics/rattle",
  "upstream_revision": "$revision",
  "upstream_files_modified": [],
  "compiler_sha256": "$compiler",
  "antt_sha256": "$antt",
  "proof_results_sha256": "$checked"
}
JSON

# Every link has to resolve inside the package.
while IFS= read -r -d '' link; do
  target=$(readlink "$link")
  [[ $target != /* && $(realpath -e "$link") == "$root"/* ]] ||
    { echo "error: ${link#"$root"/} links outside the package or to nothing" >&2; exit 1; }
done < <(find "$root" -type l -print0)
[ -z "$(find "$root" ! -type f ! -type d ! -type l)" ] || { echo "error: the package has a special file" >&2; exit 1; }
if grep -rlaF -e "$HOME" -e "$work" "$root"; then echo "error: those files name a path on this machine" >&2; exit 1; fi

# shellcheck disable=SC2094 # find leaves the output out.
(cd "$root" && find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS)
mkdir -p "$out"
date=$(git -C "$source_dir" show -s --format=%ct "$revision")
LC_ALL=C tar --sort=name --mtime="@$date" --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX \
  -C "$staging" -cf - "$name" | gzip -9 -n > "$out/$name.tar.gz"
cp "$build/checked.tar.gz" "$out/swl-rattle-proof-results-v$version.tar.gz"
cp "$root/build-manifest.json" "$out/"
(cd "$out" && sha256sum "$name.tar.gz" "swl-rattle-proof-results-v$version.tar.gz" build-manifest.json | tee SHA256SUMS)
du -sh "$root" "$out"/*.gz
