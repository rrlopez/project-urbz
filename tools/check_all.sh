#!/usr/bin/env bash
# Runs all checks and prints one summary line. Exits non-zero on failure.
set -u

fail=""
output=""

data_out=$(python3 tools/validate_data.py 2>&1)
data_status=$?
output+="$data_out"$'\n'
[ "$data_status" -ne 0 ] && fail="validate_data"

gd_out=$(bash tools/check_gd.sh 2>&1)
gd_status=$?
output+="$gd_out"$'\n'
[ "$gd_status" -ne 0 ] && fail="${fail:+$fail,}check_gd"

hook_out=$(python3 tools/test_post_edit_check.py 2>&1)
hook_status=$?
output+="$hook_out"$'\n'
[ "$hook_status" -ne 0 ] && fail="${fail:+$fail,}post_edit_check"

if [ -f docs/reference/commands.md ] && grep -q "^TEST_COMMAND:" docs/reference/commands.md; then
  test_cmd=$(grep "^TEST_COMMAND:" docs/reference/commands.md | head -1 | cut -d: -f2- | sed 's/^ *//')
  test_out=$(eval "$test_cmd" 2>&1)
  test_status=$?
  output+="$test_out"$'\n'
  [ "$test_status" -ne 0 ] && fail="${fail:+$fail,}tests"
fi

echo "$output" | tail -n 30

if [ -n "$fail" ]; then
  echo "CHECK_ALL: FAIL ($fail)"
  exit 1
fi

echo "CHECK_ALL: PASS"
exit 0
