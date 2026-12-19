# shellcheck shell=bash
# Shared settings. Source this; do not run it.
# RATTLE_WORK holds the upstream checkout, caches, logs and build outputs.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
revision=$(< "$repo/RATTLE_REVISION")
[[ $revision =~ ^[0-9a-f]{40}$ ]] || { echo "RATTLE_REVISION is not a full commit" >&2; exit 1; }
work=${RATTLE_WORK:-/mnt/storage/rattle}
# shellcheck disable=SC2034 # The scripts that source this use it.
source_dir=$work/src/$revision
# Leaves four threads for the desktop. nproc inside the container follows this.
cpus=${RATTLE_CPUS:-0-$(($(nproc --all) > 8 ? $(nproc --all) - 5 : $(nproc --all) - 1))}

build_image() { # TARGET
  podman build --quiet --target "$1" --tag "localhost/rattle-$1" "$repo/container"
}

new_run() { # NAME
  run=$work/runs/$(date -u +%Y%m%dT%H%M%SZ)-$1
  mkdir -p "$run"
  echo "Logs: $run"
}

# contain TARGET [PODMAN OPTION..] -- COMMAND.. runs with no home folder, credentials or host caches.
contain() {
  local image=$1 options=(); shift
  while [ "$1" != -- ]; do options+=("$1"); shift; done; shift
  nice -n 10 podman run --rm --init --security-opt no-new-privileges \
    --memory "${RATTLE_MEMORY:-48g}" --memory-swap "${RATTLE_MEMORY:-48g}" --pids-limit 16384 --shm-size 2g \
    "${options[@]}" "localhost/rattle-$image" taskset -c "$cpus" "$@"
}
