#!/usr/bin/env python3
"""Regression test: post_edit_check.py must convert absolute Windows paths to
repo-relative forward-slash paths before dispatching to the checkers."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent / "hooks"))
import post_edit_check as hook  # noqa: E402


def main() -> int:
    repo_root = Path.cwd().resolve()
    cases = [
        (str(repo_root / "scripts" / "core" / "event_bus.gd"), "scripts/core/event_bus.gd"),
        (r"C:\some\other\repo\scripts\foo.gd", None),
    ]
    failures = []
    for file_path, expected in cases:
        got = hook.to_repo_relative(file_path)
        if got != expected:
            failures.append(f"to_repo_relative({file_path!r}) = {got!r}, expected {expected!r}")

    if failures:
        print("\n".join(failures))
        print(f"TEST_POST_EDIT_CHECK: FAIL ({len(failures)} error(s))")
        return 1

    print("TEST_POST_EDIT_CHECK: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
