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
  # Single-file mode expects a repo-relative, forward-slash path (the post-edit
  # hook converts absolute paths before calling us).
  if [[ "$1" == *\\* || "$1" == /* ]]; then
    echo "check_gd.sh: expected a repo-relative forward-slash path, got: $1" >&2
    exit 1
  fi
  files=("$1")
else
  mapfile -t files < <(find scripts tests tools/godot -name '*.gd' 2>/dev/null)
fi

fail=0
for f in "${files[@]}"; do
  rel="${f#./}"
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
