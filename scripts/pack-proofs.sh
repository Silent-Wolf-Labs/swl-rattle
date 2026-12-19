#!/usr/bin/env bash
# Runs the smoke tests, and checks the logic and library with the new compiler and packs the results.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
new_run smoke
build_image builder > /dev/null
mkdir -p "$work/bazel"
contain builder --volume "$source_dir:/src" --volume "$work/bazel:/root/.cache" --volume "$run:/run/log" \
  --workdir /src/rattle -- bash -c '
    set -euo pipefail
    { time bootstrap/pack-checked.sh; } 2>&1 | tee /run/log/pack-checked.log
    echo hello > /run/log/expected
    bazel run //tests/programs/cat < /run/log/expected > /run/log/actual 2> /run/log/cat.log
    cmp /run/log/expected /run/log/actual
    { time bazel test //tests/runner/stack:stack_test; } 2>&1 | tee /run/log/stack.log
    cat /sys/fs/cgroup/memory.peak > /run/log/peak-memory-bytes
    bazel shutdown'
echo "Smoke tests passed."
