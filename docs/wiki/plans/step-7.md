# Step 7 plan: DataRegistry + in-engine validator
Goal: autoload loads every /data/**/*.json into `{type: {id: Dictionary}}`; validator (debug builds, at startup) reports required-field, dangling-ref and duplicate-ID errors as `res://data/<file>: <field>: <message>`.

## Files
- NEW scripts/core/data_registry.gd (`extends Node`, autoload `DataRegistry`)
- NEW scripts/core/data_validator.gd (`class_name DataValidator extends RefCounted`, pure, no autoload)
- NEW data/items/pandesal_bag.json, data/items/stamped_clearance.json (section 10 verbatim; effects_on_use as in template)
- NEW data/locations/tabing_ilog.json (section 9 example; drop `scene` path on sari_sari_store since scene does not exist? -> Open Q1)
- NEW tests/fixtures/data_broken/items/broken_item.json (missing `type`, bad `name_key`; NOT in /data so check_all stays green)
- NEW tests/unit/test_data_registry.gd, tests/unit/test_data_validator.gd
- EDIT project.godot: add `DataRegistry` as FIRST autoload (before EventBus; it depends on nothing, later systems will read it)
- EDIT data/text/en.json: add `item.pandesal_bag`, `item.stamped_clearance`, `loc.sari_sari_store`, `loc.poso`, `loc.court` (placeholder English)
- EDIT tools/validate_data.py: add `validate_item()` / `validate_locations()` with the SAME required-field rules (keeps Python and GDScript consistent; check_all stays green)
- Leave scripts/data/object_loader.gd untouched (migration is a later step; no unrelated refactors).

## Schema sections used (required fields only from template examples)
- Items (s10): id, name_key, type, stackable(bool), value_pesos(int). Optional: tags, can_be_forged, effects_on_use. Refs: name_key in en.json; need_delta.need in rules/needs.json ids.
- Locations (s9): district, locations[] with id, name_key, tags, anchors. Location IDs registered under type `locations`.
- Objects (s11 per Step 3) and needs (s11) are registered too; reuse the existing Python rules (objects: id/name_key/actions[].id/label_key/duration_min).
- Type = first folder under /data (`items`, `locations`, `objects`, `rules`, `text`). Files without top-level `id` (needs.json, memory.json, en.json, district files) stored by file stem; district files also index each `locations[].id`.

## API (data_registry.gd)
- `signal data_loaded(error_count: int)` local signal (no EventBus coupling needed; Open Q3)
- `func load_all(root: String = "res://data") -> void` # scan + parse + index, then validate if OS.is_debug_build()
- `func get_entry(type: String, id: String) -> Dictionary` # empty Dictionary if missing
- `func has_entry(type: String, id: String) -> bool`
- `func get_ids(type: String) -> PackedStringArray`
- `func get_errors() -> PackedStringArray` # parse + validation errors
- `_ready()` calls `load_all()`; errors go through `push_error()` and a summary `print("DATA_REGISTRY: N error(s)")`.
## API (data_validator.gd)
- `static func validate(index: Dictionary, sources: Dictionary, text_keys: Dictionary) -> PackedStringArray` # sources maps type/id -> file path
- helpers `_require(file, dict, field, type_name)`, `_check_ref(file, field, type, id)`, duplicate detection done during indexing (records both paths).
- Ref types checked now: items, locations, needs, text keys. npcs/quests/clues/flags: hook exists (`_check_ref` with type name) but no data yet; flags have no registry file -> skip (Open Q2).

## Tasks (ordered)
1. Verify APIs (below); record in docs/reference/godot-api-notes.md.
2. data_validator.gd + unit tests on in-memory dictionaries (missing field, wrong type, dangling ref, duplicate).
3. data_registry.gd recursive scan + JSON parse errors (file + line via JSON.get_error_line()).
4. Sample data + en.json keys; registry test loads res://data, expects 0 errors, finds pandesal_bag / sari_sari_store.
5. Registry test with `load_all("res://tests/fixtures/data_broken")` asserts error string contains file name and field `type`.
6. Extend validate_data.py; run python3 tools/validate_data.py then bash tools/check_all.sh.
7. Manual: copy broken fixture into data/items/, run game, see readable error; delete it, error clears.

## Tests
Valid samples load; broken fixture -> clear error with file+field; duplicate ID across two fixture files; dangling need/location ref; parse error reports line. Fixtures for duplicate/dangling under tests/fixtures/data_*.

## Godot APIs to verify
DirAccess.open/get_files/get_directories (and .json visibility in exported builds / .import remap), FileAccess.get_file_as_string, JSON.new().parse + get_error_message/get_error_line, OS.is_debug_build, push_error, autoload order semantics in 4.7.

## Risks / Open questions
- Q1: Section 9 `scene` path points to a non-existent .tscn; keep verbatim (no scene check) or omit? Plan: keep, don't validate scene paths.
- Q2: No flags registry in templates; "flags where definable" = skipped for now. Confirm.
- Q3: Should validation failure block startup (assert/quit) or only log? Plan: log only.
- Q4: Broken file lives in tests/fixtures (not /data) so check_all passes; prompt implies /data. Confirm acceptable.
- Risk: double validation logic (Python + GDScript) can drift; keep rule lists mirrored and noted in spec card.
