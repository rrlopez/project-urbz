# Spec card: data-registry-validator

## Purpose
DataRegistry autoload loads all /data JSON at startup into dictionaries by type and ID. A validator checks required fields, referenced-ID existence, and duplicate IDs, so bad content fails fast instead of crashing in play.

## Data files and schema sections
Loads every `*.json` under `/data`. Required-field lists per file type come from `docs/design/UGNAYAN_data_templates.md` — OPEN: file missing from docs/design (see open-questions.md).

## Rules and numbers
- Loads all JSON files in /data at startup into dictionaries keyed by type and ID (prompt sequence Step 7).
- Validator checks (Step 7):
  - Required fields for each file type (per data templates — OPEN until file supplied).
  - All referenced IDs exist: npcs, locations, items, quests, clues, flags where definable.
  - Duplicate IDs.
- Errors print clearly with file name and field.
- Validator runs on startup in debug builds.
- IDs are snake_case, unique, never reused (`.claude/rules/data-json.md`).

## Interfaces
- Autoload: `DataRegistry` (TBD — not yet created).
- Existing skeleton: `tools/validate_data.py` (Phase 1) — loads JSON under /data, fails on parse errors and duplicate IDs within a folder, supports `--file <path>`; cross-reference and schema checks are still `TODO` per data-templates section (same OPEN dependency).
- Functions: TBD.

## Required tests
- Three tiny valid sample files load correctly (Step 7 requirement).
- One intentionally broken file produces a clear error.
- Duplicate-ID detection across files of the same type.
- Dangling-reference detection (npc/location/item/quest/clue/flag IDs that don't exist).

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 7 (Data loader and validator)
- tools/validate_data.py (existing skeleton, Phase 1)
- docs/design/UGNAYAN_data_templates.md — MISSING, see open-questions.md
- .claude/rules/data-json.md
