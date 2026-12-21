#!/usr/bin/env bash
# Builds and runs the example, then breaks it and shows that it no longer builds.
# Puts src/main.rt back as it was at the end.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
cp src/main.rt /tmp/hello-main.rt
trap 'cp /tmp/hello-main.rt src/main.rt' EXIT

step() { printf '\n\033[1m== %s\033[0m\n' "$*"; }

step "The program, and what it promises"
cat src/main.rt

step "Build it. This proves the promise, then compiles it."
bazel build :hello || exit 1

step "Run it"
bazel-bin/hello
echo "exit code: $?"

step "Break it: 17 + 25 becomes 17 + 24"
sed -i 's/17 + 25/17 + 24/' src/main.rt
grep -n '17 + 24' src/main.rt

step "Build it again"
if bazel build :hello; then
    echo "It built, but it should have been refused" >&2
    exit 1
fi
step "Refused, because it no longer returns 42"
