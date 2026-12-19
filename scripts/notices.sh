#!/usr/bin/env bash
# Collects the licenses of everything in the compiler and the proof results, with upstream's script.
# Upstream's script resolves each crate without a lock file, which fails for serde_core 1.0.229 since
# crates.io yanked it. The patched copy is mounted over the original, so the checkout stays unchanged.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
new_run notices
build_image builder > /dev/null
mkdir -p "$work/cargo-notices" "$source_dir/rattle/build"
cp "$source_dir/rattle/bootstrap/notices.sh" "$run/notices.sh"
patch --quiet "$run/notices.sh" "$repo/patches/notices-locked-versions.patch"
RATTLE_MEMORY=4g contain builder --volume "$source_dir:/src" --volume "$work/cargo-notices:/cargo" --env CARGO_HOME=/cargo \
  --volume "$run/notices.sh:/src/rattle/bootstrap/notices.sh:ro" --workdir /src/rattle -- \
  bootstrap/notices.sh 2>&1 | tee "$run/notices.log"
