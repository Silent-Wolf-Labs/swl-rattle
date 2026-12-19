#!/usr/bin/env bash
# test-full.sh [GROUP..] runs upstream's full test suite (suite), and then the compiler's own proofs (compiler-proofs).
# Takes hours, and up to 100 GB of disk. RATTLE_JOBS=4 runs fewer steps at once, to use less memory.
# The tests run unverified programs, so they get no network. Only the first step, which runs none, has one.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
groups=("$@"); ((${#groups[@]})) || groups=(suite compiler-proofs)
for group in "${groups[@]}"; do
  [[ $group == suite || $group == compiler-proofs ]] || { echo "Unknown group: $group" >&2; exit 1; }
done
new_run full
build_image builder > /dev/null
mkdir -p "$work/bazel"
mounts=(--volume "$source_dir:/src" --volume "$work/bazel:/root/.cache" --volume "$run:/run/log" --workdir /src/rattle)
contain builder "${mounts[@]}" -- bash -c '
  bazel build --nobuild --curses=no --define checked=off //... //compiler:proved //compiler:verdicts > /run/log/fetch.log 2>&1
  status=$?; bazel shutdown; exit $status'
echo "Fetched everything. The rest has no network."
contain builder "${mounts[@]}" --env JOBS="${RATTLE_JOBS:-auto}" --network none -- bash -c '
  group() {
    local name=$1 status=0 started=$SECONDS; shift
    bazel test --jobs="$JOBS" --curses=no --color=no --build_event_json_file="/run/log/$name.json" "$@" > "/run/log/$name.log" 2>&1 || status=$?
    echo "$name exit $status, $((SECONDS - started)) s" | tee -a /run/log/results
  }
  for name; do
    case $name in
      suite) group suite --define checked=off //... ;;
      compiler-proofs) group compiler-proofs //compiler:proved //compiler:verdicts ;;
    esac
  done
  cat /sys/fs/cgroup/memory.peak > /run/log/peak-memory-bytes
  bazel shutdown
  ! grep -qv "exit 0," /run/log/results' bash "${groups[@]}"
