#!/usr/bin/env bash
# Runs the tests, then exports the Windows build to build/windows/.
# Usage: tools/build.sh [path-to-godot]
set -euo pipefail
GODOT="${1:-${GODOT:-godot}}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script res://tests/run_tests.gd
mkdir -p build/windows
"$GODOT" --headless --path . --export-release "Windows Desktop" build/windows/HouseOfDouglas.exe
ls -la build/windows

# Smoke test: export for Linux and check the exported game loads its data files.
if [ -f "$HOME/.local/share/godot/export_templates/4.6.3.stable/linux_release.x86_64" ]; then
  mkdir -p build/linux
  "$GODOT" --headless --path . --export-release "Linux smoke test" build/linux/hod.x86_64 >/dev/null 2>&1
  OUT=$(build/linux/hod.x86_64 --headless --quit-after 20 2>&1 || true)
  if echo "$OUT" | grep -q "data ok" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then
    echo "SMOKE TEST: exported build loads data OK"; echo "$OUT" | grep -E "map built" || true
  else
    echo "$OUT" | tail -20; echo "SMOKE TEST FAILED"; exit 1
  fi
fi
