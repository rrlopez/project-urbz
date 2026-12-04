class_name SaveLogic
extends RefCounted
## Pure save-shape helpers (no autoload/scene-tree access): version stamping,
## migration and slot file paths. Safe to unit test directly; SaveManager
## (scripts/save/save_manager.gd) is the only thing that reads/writes the
## actual save files (data_templates.md section 15).

## Current save shape version. Bump this and add a migration step whenever
## the shape changes (data_templates.md section 15: "Always include a
## `version` and write migration code when the schema changes").
const CURRENT_VERSION: int = 1

## Migration steps keyed by the version they migrate FROM (e.g. 1 -> the step
## that turns a v1 save into a v2 one). Empty for now: version 1 is the first
## save shape ever written, so there is nothing to migrate yet.
const _MIGRATIONS: Dictionary = {}

## Returns slot's save file path under user:// (SaveManager.AUTOSAVE_SLOT is a
## dedicated slot index, separate from the 3 manual slots, so it never
## collides with "Slot 1/2/3").
static func slot_path(slot: int) -> String:
	return "user://save_slot_%d.json" % slot

## Stamps snapshot with CURRENT_VERSION; snapshot already carries every other
## top-level save key, assembled by SaveManager/GameState.to_save.
static func build(snapshot: Dictionary) -> Dictionary:
	var result: Dictionary = snapshot.duplicate(true)
	result["version"] = CURRENT_VERSION
	return result

## Runs data through every migration step between its declared version and
## CURRENT_VERSION. A missing `version` defaults to 1 with a warning; a
## version above CURRENT_VERSION is rejected (returns {} with a warning,
## since this build has no idea how to read a newer save shape).
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var version: int
	if result.has("version"):
		version = int(result["version"])
	else:
		push_warning("[SaveLogic] migrate: missing 'version', defaulting to 1")
		version = 1
	if version > CURRENT_VERSION:
		push_warning("[SaveLogic] migrate: save version %d is newer than supported %d" % [version, CURRENT_VERSION])
		return {}
	while version < CURRENT_VERSION:
		var step: Callable = _MIGRATIONS.get(version, Callable())
		if not step.is_valid():
			break
		result = step.call(result)
		version += 1
	result["version"] = CURRENT_VERSION
	return result
