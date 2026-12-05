class_name SaveLogic
extends RefCounted
## Pure save-shape helpers (no autoload/scene-tree access): version stamping,
## migration and slot file paths. Safe to unit test directly; SaveManager
## (scripts/save/save_manager.gd) is the only thing that reads/writes the
## actual save files (data_templates.md section 15).

## Current save shape version. Bump this and add a migration step whenever
## the shape changes (data_templates.md section 15: "Always include a
## `version` and write migration code when the schema changes").
const CURRENT_VERSION: int = 2

## Returns the migration Callable for the given from_version, or an invalid
## Callable if none exists. Keeps _MIGRATIONS logic without a const Dict of Callables.
static func _get_migration(from_version: int) -> Callable:
	match from_version:
		1:
			return _migrate_v1_to_v2
	return Callable()

## v1 -> v2: adds player.stats (all 6 at baseline 2), skills, perks, titles,
## growth_points (4 for migrated saves), check_log, claimed_gp_milestones,
## daily_action_counters, mentor_unlocked.
static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var player: Dictionary = (result.get("player", {}) as Dictionary).duplicate(true)
	if not player.has("stats"):
		player["stats"] = {
			"sipag": 2, "diskarte": 2, "pakikisama": 2,
			"talino": 2, "tapang": 2, "tibay": 2
		}
	if not player.has("skills"):
		player["skills"] = {}
	if not player.has("perks"):
		player["perks"] = []
	if not player.has("titles"):
		player["titles"] = []
	if not player.has("growth_points"):
		player["growth_points"] = 4
	if not player.has("check_log"):
		player["check_log"] = []
	if not player.has("claimed_gp_milestones"):
		player["claimed_gp_milestones"] = {}
	if not player.has("daily_action_counters"):
		player["daily_action_counters"] = {}
	if not player.has("mentor_unlocked"):
		player["mentor_unlocked"] = {}
	result["player"] = player
	return result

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
		var step: Callable = _get_migration(version)
		if not step.is_valid():
			break
		result = step.call(result)
		version += 1
	result["version"] = CURRENT_VERSION
	return result
