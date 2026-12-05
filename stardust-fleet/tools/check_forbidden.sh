#!/usr/bin/env bash
# Role: Detect Godot 3 syntax mixed into Godot 4 GDScript (common local-LLM mistake)
# Usage: bash tools/check_forbidden.sh [project_root]
# Author: YeonJu / Version : 1.0
set -u

ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
SCAN_DIRS=("$ROOT/scripts" "$ROOT/tests")

# pattern|reason
RULES=(
  '^[[:space:]]*onready[[:space:]]+var|use @onready'
  '^[[:space:]]*export[[:space:]]*(\(|var)|use @export'
  'yield[[:space:]]*\(|use await'
  'KinematicBody2D|use CharacterBody2D'
  'KinematicBody3D|use CharacterBody3D'
  '\.connect[[:space:]]*\("|use signal.connect(callable)'
  '^[[:space:]]*tool[[:space:]]*$|use @tool'
)

FOUND=0
for dir in "${SCAN_DIRS[@]}"; do
  [ -d "$dir" ] || continue
  for rule in "${RULES[@]}"; do
    PATTERN="${rule%%|*}"
    REASON="${rule##*|}"
    HITS="$(grep -rnE --include='*.gd' -e "$PATTERN" "$dir" 2>/dev/null || true)"
    if [ -n "$HITS" ]; then
      echo "FORBIDDEN ($REASON):"
      echo "$HITS" | sed 's/^/  /'
      FOUND=1
    fi
  done
done

if [ "$FOUND" -eq 0 ]; then
  echo "FORBIDDEN SYNTAX CHECK OK"
  exit 0
fi
exit 1
