#!/usr/bin/env bash
# Runs upstream's full test suite, and then the compiler's own proofs. Takes hours, and up to 100 GB of disk.
# The tests run unverified programs, so they get no network. Only the first step, which runs none, has one.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
new_run full
build_image builder > /dev/null
mkdir -p "$work/bazel"
mounts=(--volume "$source_dir:/src" --volume "$work/bazel:/root/.cache" --volume "$run:/run/log" --workdir /src/rattle)
contain builder "${mounts[@]}" -- bash -c '
  bazel build --nobuild --curses=no --define checked=off //... //compiler:proved //compiler:verdicts > /run/log/fetch.log 2>&1
  status=$?; bazel shutdown; exit $status'
echo "Fetched everything. The rest has no network."
contain builder "${mounts[@]}" --network none -- bash -c '
  group() {
    local name=$1 status=0 started=$SECONDS; shift
    bazel test --curses=no --color=no --build_event_json_file="/run/log/$name.json" "$@" > "/run/log/$name.log" 2>&1 || status=$?
    echo "$name exit $status, $((SECONDS - started)) s" | tee -a /run/log/results
  }
  group suite --define checked=off //...
  group compiler-proofs //compiler:proved //compiler:verdicts
  cat /sys/fs/cgroup/memory.peak > /run/log/peak-memory-bytes
  bazel shutdown
  ! grep -qv "exit 0," /run/log/results'
