#!/usr/bin/env bash
# Checks the scripts and workflows. Needs shellcheck, actionlint and zizmor.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
shellcheck -x scripts/*.sh
actionlint
zizmor --offline --quiet .github/workflows
python3 - scripts/*.py <<'P'
import ast, sys
for path in sys.argv[1:]: ast.parse(open(path).read(), path)
P
scripts/test-release-gate.sh
echo "PASS lint"
