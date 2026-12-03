# Spec card: data-registry-validator

## Purpose
DataRegistry autoload loads all /data JSON at startup into dictionaries by type and ID. A validator checks required fields, referenced-ID existence, and duplicate IDs, so bad content fails fast instead of crashing in play.

## Data files and schema sections
Loads every `*.json` under `/data`, laid out per data-templates section 0 (Conventions / folder layout): `npcs/`, `schedules/`, `quests/`, `dialogue/`, `items/`, `events/`, `culture/`, `stats/`, `skills/`, `jobs/`, `titles/`, `locations/`, `city_state.json`, `factions.json`, `rules/`, `text/en.json`. Required-field lists per file type follow each system's own spec card (schema sections cited there).

## Rules and numbers
- IDs: `snake_case`, unique per file type, never reused (section 0; `.claude/rules/data-json.md`). Reference other content by ID only.
- Loads all JSON files in /data at startup into dictionaries keyed by type and ID (prompt sequence Step 7).
- Validator checks (Step 7, section 0):
  - Required fields for each file type (per that system's schema section).
  - All referenced IDs exist: npcs, locations, items, quests, clues, flags where definable.
  - Duplicate IDs within a type.
- Errors print clearly with file name and field.
- Validator runs on startup in debug builds.
- Player-facing text uses localization keys resolved against `/data/text/en.json` (section 0); inline text is acceptable only in early prototypes.

## Interfaces
- Autoload `DataRegistry` (scripts/core/data_registry.gd, first in project.godot, before EventBus): recursively scans `res://data`, parses JSON (reports parse-error file/line/message), indexes entries by type (top folder) then ID, including sub-indexing `locations[].id` and `needs[].id`. Functions: `load_all(root)`, `get_entry(type, id)`, `has_entry(type, id)`, `get_ids(type)`, `get_errors()`. Signal: `data_loaded(error_count)`. Validation runs only when `OS.is_debug_build()`, logs via `push_error`, never blocks startup.
- `DataValidator` (scripts/core/data_validator.gd): static/pure, no autoload. Checks required fields for items/locations/objects/needs and dangling refs (needs, text keys). Flag-reference checks are skipped — no flags registry file exists yet in the data templates (open question).
- `tools/validate_data.py` (Phase 1 + Step 3 + Step 5 + Step 7) — same checks as above mirrored on the Python side: `validate_item()`, `validate_locations()`, `load_need_ids()` added in Step 7, plus the existing `objects/` and `needs.json` checks. Supports `--file <path>`.
- Interim loader: `scripts/data/object_loader.gd` (`ObjectLoader`, Step 3) — still a stand-in for `/data/objects/<id>.json` only; migrating callers to `DataRegistry` is not yet done.

## Required tests
- Three tiny valid sample files load correctly (Step 7 requirement).
- One intentionally broken file produces a clear error.
- Duplicate-ID detection across files of the same type.
- Dangling-reference detection (npc/location/item/quest/clue/flag IDs that don't exist).

## Source refs
- docs/design/UGNAYAN_data_templates.md section 0 (Conventions, folder layout)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 7 (Data loader and validator)
- tools/validate_data.py (existing skeleton, Phase 1)
- .claude/rules/data-json.md
