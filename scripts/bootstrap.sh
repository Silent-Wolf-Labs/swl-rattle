#!/usr/bin/env bash
# Fetches the pinned upstream source and bootstraps the compiler from it, without a network.
# Stage 1 takes up to 4.3 GB per job, and would otherwise size itself from the host's memory.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
jobs=${RATTLE_JOBS:-10}
new_run bootstrap
mkdir -p "$source_dir" "$work/cargo"

if [ ! -d "$source_dir/.git" ]; then
  git -C "$source_dir" init -q
  git -C "$source_dir" fetch -q --depth 1 https://github.com/anthropics/rattle.git "$revision"
  git -C "$source_dir" checkout -q --detach "$revision"
fi
[ "$(git -C "$source_dir" rev-parse HEAD)" = "$revision" ]
[ -z "$(git -C "$source_dir" status --porcelain)" ] || { echo "$source_dir has local changes" >&2; exit 1; }

build_image builder
mounts=(--volume "$source_dir:/src" --volume "$work/cargo:/cargo" --volume "$run:/run/log" --env CARGO_HOME=/cargo)

contain builder "${mounts[@]}" --workdir /src/antt -- cargo fetch --locked 2>&1 | tee "$run/fetch.log"

contain builder "${mounts[@]}" --workdir /src/rattle --network none --cap-drop all \
  --env CARGO_NET_OFFLINE=true --env JOBS="$jobs" -- bash -c '
    set -euo pipefail
    { gcc --version | head -1; (cd ../antt && rustc -Vv && cargo -V); echo "threads $(nproc) jobs $JOBS"; } > /run/log/versions.log
    status=0
    { time ./bootstrap.sh; } > >(tee /run/log/bootstrap.log) 2>&1 || status=$?
    cat /sys/fs/cgroup/memory.peak > /run/log/peak-memory-bytes
    du -sb build | cut -f1 > /run/log/build-size-bytes
    exit $status'
(cd "$source_dir/rattle/build" && sha256sum rattle) | tee "$run/compiler.sha256"
