#!/usr/bin/env bash
# Proves and runs the consumer fixture in the image, and checks that the image refuses a broken contract.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
new_run image
version=$(< "$repo/VERSION")
# contain runs localhost/rattle-toolchain, so this always points that name at the image that scan.sh just built.
podman tag "localhost/swl-rattle:$version" localhost/rattle-toolchain:latest
RATTLE_MEMORY=12g contain toolchain --volume "$repo/tests/consumer:/fixture:ro" \
  --volume "$repo/tests/antt:/antt-fixture:ro" --volume "$repo/scripts/antt-steps.sh:/antt-steps.sh:ro" --volume "$run:/run/log" -- bash -c '
  set -euo pipefail
  rattle --help > /run/log/help 2>&1 || { cat /run/log/help; exit 1; }
  [ "$(command -v antt)" = /opt/rattle/bin/antt ]
  bash /antt-steps.sh /opt/rattle /run/log
  cp -r /fixture/. /work && cd /work && echo 9.3.1 > .bazelversion
  printf "bazel_dep(name = \"rattle\")\nlocal_path_override(module_name = \"rattle\", path = \"/opt/rattle/rattle\")\n" > MODULE.bazel
  build() { bazel build --curses=no --jobs=8 --local_resources=cpu=8 --local_resources=memory=8000 :program > "/run/log/$1.log" 2>&1; }
  build valid || { tail -40 /run/log/valid.log; exit 1; }
  status=0; bazel-bin/program || status=$?; [ $status = 42 ]
  sed -i "s/result ≡ 42/result ≡ 43/" src/main.rt
  if build broken; then echo "a false claim was accepted"; exit 1; fi
  grep -q "goal returns.*result ≡ 43" /run/log/broken.log
  bazel shutdown'
echo "PASS the image proves and runs the fixture, and refuses a false claim"
