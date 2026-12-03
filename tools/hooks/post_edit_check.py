#!/usr/bin/env python3
"""PostToolUse hook: runs the right checker for the file that was just written/edited."""
import json
import subprocess
import sys
from pathlib import Path


def to_repo_relative(file_path: str) -> str | None:
    """Return file_path as a forward-slash path relative to the repo root, or None if outside it."""
    repo_root = Path.cwd().resolve()
    try:
        abs_path = Path(file_path).resolve()
        rel = abs_path.relative_to(repo_root)
    except (OSError, ValueError):
        return None
    return str(rel).replace("\\", "/")


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0

    file_path = payload.get("tool_input", {}).get("file_path", "")
    if not file_path:
        return 0

    rel_path = to_repo_relative(file_path)
    if rel_path is None:
        return 0

    if rel_path.endswith(".gd"):
        result = subprocess.run(["bash", "tools/check_gd.sh", rel_path], capture_output=True, text=True)
    elif rel_path.endswith(".json") and rel_path.startswith("data/"):
        result = subprocess.run(
            ["python3", "tools/validate_data.py", "--file", rel_path], capture_output=True, text=True
        )
    else:
        return 0

    if result.returncode != 0:
        output = (result.stdout + result.stderr).strip()
        sys.stderr.write("\n".join(output.splitlines()[:30]))
        return 2

    return 0


if __name__ == "__main__":
    sys.exit(main())
