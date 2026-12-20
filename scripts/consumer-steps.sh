#!/usr/bin/env bash
# Runs inside the clean container. See test-consumer.sh.
set -euo pipefail
mode=$1 prefix=$2 log=/run/log
passed() { echo "PASS $*" | tee -a "$log/results"; }
failed() { echo "FAIL $*" | tee -a "$log/results" >&2; exit 1; }

for tool in rattle antt cargo rustc; do ! command -v $tool > /dev/null || failed "the container already has $tool"; done
[ ! -e /root/.cache ] || failed "the container already has a cache"

echo "INFO memory limit $(cat /sys/fs/cgroup/memory.max)" | tee -a "$log/results"
(cd /dist && sha256sum --check --quiet SHA256SUMS) || failed "checksums"
mkdir -p "$prefix" /tmp/damaged
cp /dist/*.tar.gz /dist/build-manifest.json /dist/SHA256SUMS /tmp/damaged
printf x | dd of="$(ls /tmp/damaged/rattle-toolchain-*.tar.gz)" bs=1 seek=100000 conv=notrunc status=none
if (cd /tmp/damaged && sha256sum --check --quiet SHA256SUMS 2> /dev/null); then failed "a damaged archive was accepted"; fi
rm -r /tmp/damaged
passed "checksums accept the archive and refuse a damaged one"

tar -xzf /dist/rattle-toolchain-*.tar.gz -C "$prefix"
root=$(echo "$prefix"/rattle-toolchain-*)
(cd "$root" && sha256sum --check --quiet SHA256SUMS) || failed "installed files"
passed "installed at $root"

bash /antt-steps.sh "$root" "$log"

options=(--jobs=12 --local_resources=cpu=12 --local_resources=memory=10900)
if [ "$mode" = results ]; then
  tar -xzf /dist/rattle-proof-results-*.tar.gz -C "$root/rattle/build"
  options+=(--define checked=take)
fi

cp -r /fixture /root/app && cd /root/app && chmod -R u+w .
echo 9.3.1 > .bazelversion
cat > MODULE.bazel <<M
bazel_dep(name = "rattle")
local_path_override(module_name = "rattle", path = "$root/rattle")
M
cat > .bazelrc <<'R'
build --incompatible_strict_action_env
build --sandbox_default_allow_network=false
R

build() { bazel build "${options[@]}" --curses=no --color=no "$@"; }
build --nobuild :program > "$log/analysis.log" 2>&1 || { tail -40 "$log/analysis.log"; failed "analysis"; }
passed "analysis"

started=$SECONDS
build --build_event_json_file="$log/events.json" :program > "$log/build.log" 2>&1 || { tail -80 "$log/build.log"; failed "proved build"; }
passed "proved build in $((SECONDS - started)) s"
cp bazel-bin/program.verdict.axioms "$log/axioms" 2> /dev/null || echo "no axioms file" > "$log/axioms"
executed() { grep -qE "\"mnemonic\":\"($1)\",\"actionsExecuted\"" "$log/events.json"; }
# The first shows that the pattern works, and that a verdict was really checked.
executed RattleVerdict || failed "no verdict was checked"
if executed 'Rustc|CargoBuildScriptRun|CppCompile|AnttCheck'; then failed "the build compiled something besides the program"; fi
passed "nothing rebuilt the compiler or AnTT"

run() { local status=0; bazel-bin/program || status=$?; echo $status; }
[ "$(run)" = 42 ] || failed "the program didn't exit with 42"
passed "the program exits with 42"

# refuse NAME PATTERN: the build has to fail, and for the reason that PATTERN names.
refuse() {
  if build :program > "$log/$1.log" 2>&1; then failed "$1 was accepted"; fi
  grep -qE "$2" "$log/$1.log" || { tail -60 "$log/$1.log"; failed "$1 failed for another reason"; }
  passed "$1 is refused"
}
sed -i 's/if x < y { y } else { x }/if x < y { x } else { y }/' src/main.rt
refuse wrong-body 'where it asks for `larger-ensures-as-written'
cp /fixture/src/main.rt src/main.rt
sed -i 's/result ≡ 42/result ≡ 43/' src/main.rt
refuse wrong-claim 'goal returns.*result ≡ 43'
cp /fixture/src/main.rt src/main.rt
build :program > "$log/restored.log" 2>&1 || failed "the restored program"
[ "$(run)" = 42 ] || failed "the restored program's result"
passed "the restored program is proved again"

if [ "$mode" = results ]; then
  bazel clean --expunge > /dev/null 2>&1
  truncate -s -20000 "$root"/rattle/build/checked/*.tar
  refuse cut-results "error: .*/build/checked/.*(is damaged|has a link)"
  # Changed contents in a valid tar. This records what happens, since upstream calls these files trusted.
  rm -r "$root/rattle/build/checked"
  tar -xzf /dist/rattle-proof-results-*.tar.gz -C "$root/rattle/build"
  bazel clean --expunge > /dev/null 2>&1
  for entry in "$root"/rattle/build/checked/*.tar; do
    unpacked=$(mktemp -d)
    tar -xf "$entry" -C "$unpacked"
    file=$(find "$unpacked" -type f ! -name key -size +2k | sort | sed -n 1p)
    if [ -n "$file" ]; then
      printf '\377\376\375' | dd of="$file" bs=1 seek=$(($(stat -c %s "$file") / 2)) conv=notrunc status=none
      (cd "$unpacked" && tar --sort=name --mtime=@0 --owner=0 --group=0 -cf "$entry" -- *)
    fi
    rm -r "$unpacked"
  done
  if build :program > "$log/changed-results.log" 2>&1; then
    echo "NOTE upstream accepts results with changed contents" | tee -a "$log/results"
  else
    echo "NOTE results with changed contents are refused" | tee -a "$log/results"
  fi
fi
[ -z "$(cd "$root" && sha256sum --check --quiet SHA256SUMS 2>&1)" ] || failed "a build changed the installation"
passed "the installation is unchanged"
cat /sys/fs/cgroup/memory.peak > "$log/peak-memory-bytes"
du -sh /root/.cache | tee "$log/cache-size"
bazel shutdown
