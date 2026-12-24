#!/bin/bash
# Usage: tests/run.sh [part of a test file name]
# Runs each test file in its own Godot, side by side, at most 4 at a time.
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
files=$(ls tests | grep '^test_.*\.gd$' | grep -F -- "${1:-}" | sed 's/\.gd$//')
[ -n "$files" ] || { echo "no tests matched"; exit 1; }
echo "$files" | xargs -P 4 -I{} sh -c \
  '"$GODOT" --headless --path . --fixed-fps 60 --quit-after 200000 --script tests/run.gd -- "$1.gd" >"$2/$1" 2>&1' _ {} "$logs"

failed=0
for file in $files; do
  grep -v '^Godot Engine\|^$' "$logs/$file"
  # A test that crashes while awaiting never reports, so require the final line.
  if grep -q "SCRIPT ERROR" "$logs/$file" || ! grep -q "^ALL PASSED" "$logs/$file"; then
    echo "FAILED: $file"
    failed=1
  fi
done
[ $failed = 0 ] && echo "EVERY FILE PASSED ($(cat "$logs"/* | grep -c '^test_') tests)"
exit $failed
