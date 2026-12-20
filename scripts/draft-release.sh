#!/usr/bin/env bash
# draft-release.sh [DIST]: uploads the files to a draft release, which only people with write access can see.
# Pushing the version's tag then starts the release workflow. See docs/RELEASING.md.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
dist=$(realpath "${1:-$repo/dist}") tag=v$(< "$repo/VERSION")
cd "$repo"
[ -z "$(git status --porcelain)" ] || { echo "error: commit your changes first" >&2; exit 1; }
cmp release/SHA256SUMS "$dist/SHA256SUMS" || { echo "error: release/SHA256SUMS is for other files" >&2; exit 1; }
scripts/check-package.sh "$dist"
if gh release view "$tag" > /dev/null 2>&1; then echo "error: $tag already exists" >&2; exit 1; fi
mapfile -t files < <(awk -v dist="$dist" '{ print dist "/" $2 }' release/SHA256SUMS)
gh release create "$tag" --draft --prerelease --title "$tag" --notes-file release/notes.md "${files[@]}" "$dist/SHA256SUMS"
echo "The draft is ready. To start the checks: git tag $tag && git push origin $tag"
