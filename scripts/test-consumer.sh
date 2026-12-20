#!/usr/bin/env bash
# test-consumer.sh MODE [DIST]: installs the archive in a clean container, as a user would, and tests it.
#   cold      checks every library proof, at one path
#   results   takes the recorded proof results, at another path, and also damages them
# The container has gcc, curl and Bazelisk. It has no compiler, checkout or Bazel cache.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
mode=${1:?cold or results} dist=$(realpath "${2:-$repo/dist}")
case $mode in cold) prefix=/opt/one ;; results) prefix=/srv/another/place ;; *) echo "unknown mode $mode" >&2; exit 2 ;; esac
new_run "consumer-$mode"
build_image consumer > /dev/null
# The log folder is the only thing that the container can write outside itself.
RATTLE_MEMORY=${RATTLE_CONSUMER_MEMORY:-16g} contain consumer --volume "$dist:/dist:ro" --volume "$repo/tests/consumer:/fixture:ro" \
  --volume "$repo/tests/antt:/antt-fixture:ro" --volume "$repo/scripts/antt-steps.sh:/antt-steps.sh:ro" \
  --volume "$repo/scripts/consumer-steps.sh:/consumer-steps.sh:ro" --volume "$run:/run/log" \
  -- bash /consumer-steps.sh "$mode" "$prefix" 2>&1 | tee "$run/consumer.log"
