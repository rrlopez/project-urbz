#!/usr/bin/env python3
"""PostToolUse hook: runs the right checker for the file that was just written/edited."""
import json
import subprocess
import sys


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0

    file_path = payload.get("tool_input", {}).get("file_path", "")
    if not file_path:
        return 0

    norm = file_path.replace("\\", "/")

    if norm.endswith(".gd"):
        result = subprocess.run(["bash", "tools/check_gd.sh", file_path], capture_output=True, text=True)
    elif norm.endswith(".json") and "/data/" in norm:
        result = subprocess.run(
            ["python3", "tools/validate_data.py", "--file", file_path], capture_output=True, text=True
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
