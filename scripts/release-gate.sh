#!/usr/bin/env bash
# Decides whether this workflow run may release. Adapted from osmocore-rs.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
fail() { echo "error: $1" >&2; exit 1; }
[[ ${GITHUB_EVENT_NAME:-} == push && ${GITHUB_REF_TYPE:-} == tag ]] || fail "a release needs a tag push"
tag=${RELEASE_TAG:?}
number='(0|[1-9][0-9]*)'
[[ $tag =~ ^v$number\.$number\.$number(-(alpha|beta|rc)\.$number)?$ ]] || fail "$tag is not a version tag"
[[ ${REF_PROTECTED:-false} == true ]] || fail "$tag is not protected by a ruleset"
version=$(< VERSION)
[[ $tag == "v$version" ]] || fail "the tag is $tag and VERSION is $version"
commit=$(git rev-parse HEAD)
[[ $commit == "${GITHUB_SHA:?}" && $commit == "$(git rev-parse "refs/tags/$tag^{commit}")" ]] ||
  fail "the checkout is not the tagged commit"
branch=${RELEASE_BRANCH:?}
git fetch --quiet --no-tags origin "+refs/heads/$branch:refs/remotes/origin/$branch"
git merge-base --is-ancestor "$commit" "refs/remotes/origin/$branch" || fail "$tag is not on $branch"
# The tag covers this file, so it fixes the bytes that may be released.
expected=$(printf '%s\n' "build-manifest.json" "rattle-proof-results-$tag.tar.gz" "rattle-toolchain-$tag-linux-x86_64-avx2.tar.gz")
[[ $(awk 'NF == 2 && $1 ~ /^[0-9a-f]+$/ && length($1) == 64 { print $2 }' release/SHA256SUMS | LC_ALL=C sort) == "$expected" &&
  $(wc -l < release/SHA256SUMS) == 3 ]] || fail "release/SHA256SUMS doesn't name the files of $tag"
echo "May release $tag from $commit"
