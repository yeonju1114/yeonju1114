#!/usr/bin/env bash
# Role: Quality gate (forbidden syntax -> data validation -> Godot unit tests)
# Usage: bash tools/check.sh      (exit 0 = all executed checks passed)
# Author: YeonJu / Version : 1.0
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
. "$ROOT/tools/check.conf"

FAILED=0
SKIPPED=0

echo "== [1/3] Forbidden Godot 3 syntax =="
bash "$ROOT/tools/check_forbidden.sh" "$ROOT" || FAILED=1

echo "== [2/3] Data validation =="
"$PYTHON_BIN" "$ROOT/tools/validate_data.py" "$ROOT" || FAILED=1

echo "== [3/3] Godot unit tests =="
if command -v "$GODOT_BIN" >/dev/null 2>&1; then
  # Build .godot/global_script_class_cache.cfg so class_name (TestBase, BigNum...) resolves in -s mode
  if "$GODOT_BIN" --headless --path "$ROOT" --import >/dev/null 2>&1; then
    "$GODOT_BIN" --headless --path "$ROOT" -s res://tests/run_tests.gd || FAILED=1
  else
    echo "FAIL: Godot project import failed"
    FAILED=1
  fi
else
  echo "SKIP: Godot not found (GODOT_BIN=$GODOT_BIN). GDScript tests were NOT run."
  SKIPPED=1
fi

if [ "$FAILED" -ne 0 ]; then
  echo "CHECK RESULT: FAILED"
  exit 1
fi
if [ "$SKIPPED" -ne 0 ]; then
  echo "CHECK RESULT: PASSED (with skipped Godot tests)"
  exit 0
fi
echo "CHECK RESULT: PASSED"
