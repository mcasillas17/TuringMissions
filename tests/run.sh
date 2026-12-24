#!/bin/bash
# Usage: tests/run.sh [part of a test file name]
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
out=$("$GODOT" --headless --path . --fixed-fps 60 --quit-after 200000 --script tests/run.gd -- "$@" 2>&1)
echo "$out"
# A test that crashes while awaiting never reports, so require the final line.
if echo "$out" | grep -q "SCRIPT ERROR" || ! echo "$out" | grep -q "^ALL PASSED"; then
  exit 1
fi
