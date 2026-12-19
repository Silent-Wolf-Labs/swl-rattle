#!/usr/bin/env bash
# Runs upstream's variants_test alone, with its temporary files in a new folder under RATTLE_SCRATCH.
# It copies about 7 GB for each of 45 programs, four at a time. On a slow disk it can't finish in its 3-hour limit.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
new_run variants
build_image builder > /dev/null
mkdir -p "${RATTLE_SCRATCH:=$HOME/.cache}"
free=$(df --output=avail --block-size=1G "$RATTLE_SCRATCH" | tail -1)
((free >= 80)) || { echo "$RATTLE_SCRATCH has $free GB free. This needs 80." >&2; exit 1; }
scratch=$(mktemp -d "$RATTLE_SCRATCH/rattle-variants.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
echo "Temporary files: $scratch"
contain builder --volume "$source_dir:/src" --volume "$work/bazel:/root/.cache" --volume "$run:/run/log" \
  --volume "$scratch:/scratch" --workdir /src/rattle --network none -- bash -c '
  status=0
  bazel test --curses=no --color=no --define checked=off --test_tmpdir=/scratch \
    --build_event_json_file=/run/log/variants.json //tests/programs:variants_test > /run/log/variants.log 2>&1 || status=$?
  cp bazel-testlogs/tests/programs/variants_test/test.log /run/log/variants-test.log
  cat /sys/fs/cgroup/memory.peak > /run/log/peak-memory-bytes
  bazel shutdown
  echo "variants exit $status, $SECONDS s" | tee /run/log/results
  exit $status'
