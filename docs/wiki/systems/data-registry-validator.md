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
- Autoload: `DataRegistry` (TBD — not yet created).
- Existing skeleton: `tools/validate_data.py` (Phase 1 + Step 3 + Step 5) — loads JSON under /data, fails on parse errors and duplicate IDs within a folder, supports `--file <path>`; Step 3 added an `objects/` required-field check (id/name_key/actions[].id/label_key/duration_min) and a label_key-exists-in-en.json cross-check; Step 5 added `validate_needs()` for `data/rules/needs.json` (unique snake_case IDs, start/critical in 0-100, decay_per_hour >= 0). Cross-reference and per-type schema checks for other folders are still `TODO`.
- Interim loader: `scripts/data/object_loader.gd` (`ObjectLoader`, Step 3) — loads/parses `/data/objects/<id>.json` only, no caching/registry, explicitly a stand-in until the real `DataRegistry` autoload is built in Step 7.
- Functions: TBD.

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
