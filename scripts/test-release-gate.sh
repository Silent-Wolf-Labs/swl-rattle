#!/usr/bin/env bash
# Checks that the release gate refuses each wrong input, in a throwaway repository. Adapted from osmocore-rs.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
temporary=$(mktemp -d)
trap 'rm -rf "${temporary:?}"' EXIT
mkdir "$temporary/scripts" "$temporary/release"
cp "$root/scripts/release-gate.sh" "$temporary/scripts/"
cd "$temporary"
echo 0.1.0 > VERSION
sums() { for it in rattle-toolchain-v0.1.0-linux-x86_64-avx2.tar.gz rattle-proof-results-v0.1.0.tar.gz build-manifest.json; do printf '%064d  %s\n' 0 $it; done; }
sums > release/SHA256SUMS
git init --quiet -b main
git config user.name 'Release gate test'
git config user.email release@example.invalid
commit() { git add . && git -c core.hooksPath=/dev/null -c commit.gpgsign=false commit --quiet --allow-empty -m "$1"; }
retag() { git -c tag.gpgsign=false tag -f v0.1.0 > /dev/null; GITHUB_SHA=$(git rev-parse HEAD); export GITHUB_SHA; }
commit 'On main'
git remote add origin "$temporary"
export GITHUB_EVENT_NAME=push GITHUB_REF_TYPE=tag RELEASE_TAG=v0.1.0 REF_PROTECTED=true RELEASE_BRANCH=main
retag
scripts/release-gate.sh
# reject PATTERN VARIABLE=VALUE..: the gate has to refuse, for the reason that PATTERN names.
reject() {
  local said
  if said=$(env "${@:2}" scripts/release-gate.sh 2>&1); then echo "the gate accepted: $*" >&2; exit 1; fi
  grep -q "$1" <<< "$said" || { echo "refused for another reason: $*: $said" >&2; exit 1; }
}
reject 'needs a tag push' GITHUB_EVENT_NAME=pull_request
reject 'needs a tag push' GITHUB_EVENT_NAME=workflow_dispatch
reject 'needs a tag push' GITHUB_REF_TYPE=branch
reject 'not protected' REF_PROTECTED=false
reject 'not the tagged commit' GITHUB_SHA=incorrect
for tag in 0.1.0 v01.1.0 v0.1 v0.1.0- v0.1.0-rc v0.1.0+1; do reject 'not a version tag' "RELEASE_TAG=$tag"; done
reject 'VERSION is 0.1.0' RELEASE_TAG=v0.2.0
for change in 's/v0.1.0/v0.2.0/' '1d' '1p' 's/^0/x/'; do
  sums | sed "$change" > release/SHA256SUMS
  commit 'Wrong checksums' && retag
  reject "doesn't name the files" RELEASE_TAG=v0.1.0
done
sums > release/SHA256SUMS
git checkout --quiet -b elsewhere
commit 'Not on main' && retag
reject 'not on main' RELEASE_TAG=v0.1.0
echo "PASS the release gate refuses every wrong input"
