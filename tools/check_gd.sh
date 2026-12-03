#!/usr/bin/env bash
# GDScript syntax check: runs `godot --check-only -s <file>` on every project .gd file
# (excludes addons/, which is vendored third-party code).
# Usage: tools/check_gd.sh [single_file.gd]
set -u

GODOT_BIN="./Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe"

if [ ! -f "$GODOT_BIN" ]; then
  echo "SKIP: Godot binary not found at $GODOT_BIN"
  exit 0
fi

if [ $# -ge 1 ]; then
  files=("$1")
else
  mapfile -t files < <(find scripts tests tools/godot -name '*.gd' 2>/dev/null)
fi

fail=0
for f in "${files[@]}"; do
  # Absolute paths (e.g. from the post-edit hook) use Windows separators; make them
  # repo-relative with forward slashes before turning them into a res:// path, by
  # cutting everything before a known top-level project folder.
  rel="${f//\\//}"
  rel="${rel#./}"
  case "$rel" in
    */scripts/*) rel="scripts/${rel#*/scripts/}" ;;
    */tests/*) rel="tests/${rel#*/tests/}" ;;
    */tools/godot/*) rel="tools/godot/${rel#*/tools/godot/}" ;;
  esac
  res_path="res://$rel"
  out=$("$GODOT_BIN" --headless --path . --check-only -s "$res_path" 2>&1)
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "FAIL: $f"
    echo "$out" | grep -i "error" | head -5
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "CHECK_GD: FAIL"
  exit 1
fi

echo "CHECK_GD: PASS"
exit 0
