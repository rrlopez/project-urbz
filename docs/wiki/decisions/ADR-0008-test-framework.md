# ADR-0008: Test framework (GUT)

## Context
Need a GDScript unit test framework runnable headlessly from the CLI (no editor GUI, Pro-plan/CI friendly), compatible with Godot 4.7.stable.

## Decision
Use GUT (bitwes/Gut) v9.7.1, installed by copying `addons/gut/` from the repo (no AssetLib/editor needed) and enabling it via `project.godot`'s `[editor_plugins] enabled=PackedStringArray("res://addons/gut/plugin.cfg")`. v9.7.0 was GUT's first release to state explicit 4.7 compatibility; 9.7.1 is the latest patch after that. gdUnit4's latest compatibility statement targets 4.6, so it was not chosen.

## Consequences
Tests live in `tests/unit/*.gd` extending `GutTest`. Run headlessly with the command recorded as `TEST_COMMAND` in `docs/reference/commands.md`; `tools/check_all.sh` runs it automatically. A fresh checkout needs one `godot --headless --import` before the first test run or syntax check, so GUT's global classes are registered (verified: without it, `gut_cmdln.gd` errors "Some GUT class_names have not been imported").
