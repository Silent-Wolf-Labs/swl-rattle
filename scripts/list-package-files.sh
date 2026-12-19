#!/usr/bin/env bash
# list-package-files.sh UPSTREAM: prints the tracked files that package-files.txt selects, NUL-separated.
# Fails if an entry selects nothing, so an upstream move can't silently drop files.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
includes=() excludes=(':(exclude,glob)**/nothing-here')
while read -r line; do
  case $line in
    '' | '#'*) ;;
    !*) excludes+=("${line#!}") ;;
    *) includes+=("$line") ;;
  esac
done < "$here/package-files.txt"
for path in "${includes[@]}"; do
  [ -n "$(git -C "$1" ls-files -- ":(literal)$path" | head -c 1)" ] || { echo "error: $path selects nothing" >&2; exit 1; }
done
pattern=$(printf '^%s/\n' "${excludes[@]:1}" | paste -sd '|')
git -C "$1" ls-files -z -- "${includes[@]/#/:(literal)}" | grep -zvE "$pattern"
