#!/usr/bin/env python3
"""Validates data/*.json: parse errors and duplicate ids within a folder.

TODO: schema and reference checks per docs/design/UGNAYAN_data_templates.md section.
"""
import argparse
import json
import sys
from collections import defaultdict
from pathlib import Path

DATA_DIR = Path("data")


def collect_files(single_file: str | None) -> list[Path]:
    if single_file:
        return [Path(single_file)]
    if not DATA_DIR.exists():
        return []
    return sorted(DATA_DIR.rglob("*.json"))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--file", help="validate a single file instead of all of data/")
    args = parser.parse_args()

    files = collect_files(args.file)
    errors: list[str] = []
    ids_by_folder: dict[Path, dict[str, Path]] = defaultdict(dict)

    for path in files:
        if not path.exists():
            errors.append(f"{path}: file not found")
            continue
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f"{path}: parse error: {exc}")
            continue

        item_id = payload.get("id") if isinstance(payload, dict) else None
        if item_id is not None:
            folder = path.parent
            seen = ids_by_folder[folder]
            if item_id in seen:
                errors.append(f"{path}: duplicate id '{item_id}' (also in {seen[item_id]})")
            else:
                seen[item_id] = path

    for error in errors:
        print(error)

    if errors:
        print(f"VALIDATE_DATA: FAIL ({len(errors)} error(s))")
        return 1

    print(f"VALIDATE_DATA: PASS ({len(files)} file(s) checked)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
