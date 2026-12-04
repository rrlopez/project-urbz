class_name SaveManagerAutoload
extends Node
## Autoload (registered as "SaveManager", after EventRunner in project.godot
## [autoload]). Owns the save/load pipeline: assembles the full section 15
## (+ Step 19 bookkeeping) save Dictionary from GameState/GameClock/Needs/the
## player node, writes/reads user://save_slot_<n>.json through SaveLogic, and
## autosaves to a dedicated slot on EventBus.day_changed.

## Number of manual save slots offered by the save menu ("Slot 1/2/3").
const SLOT_COUNT: int = 3
## Dedicated autosave slot index, separate from the manual slots above (so it
## is never offered as one of "Slot 1/2/3" and never collides with them;
## docs/wiki/open-questions.md).
const AUTOSAVE_SLOT: int = 100

## Slot MainMenu's Continue/Load asked the gameplay scene to load once it
## finishes loading, or -1 for none (Step 20: set before change_scene_to_file,
## consumed by the gameplay scene's own _ready() — see godot-api-notes.md
## 2026-12-04 for why this can't just be an `await` after the scene change).
var pending_load_slot: int = -1

func _ready() -> void:
	get_node("/root/EventBus").day_changed.connect(_on_day_changed)

## Returns SLOT_COUNT (method, not the const directly, so callers can reach
## it through a dynamically-typed Node reference; godot-api-notes.md 2026-12-04).
func slot_count() -> int:
	return SLOT_COUNT

## Returns AUTOSAVE_SLOT (method, same reason as slot_count()).
func autosave_slot() -> int:
	return AUTOSAVE_SLOT

## Handler for EventBus.day_changed: autosaves to the dedicated autosave slot
## at the start of every in-game day (save-load.md: "Autosave at the start of
## each day").
func _on_day_changed(_day_index: int) -> void:
	save_slot(AUTOSAVE_SLOT)

## Writes slot's full save Dictionary (GameState/GameClock/Needs/player) to
## user://save_slot_<slot>.json. Returns true on success. Emits
## EventBus.game_saved(slot) on success.
func save_slot(slot: int) -> bool:
	var snapshot: Dictionary = _build_snapshot()
	var data: Dictionary = SaveLogic.build(snapshot)
	data["saved_at"] = Time.get_unix_time_from_system()
	var path: String = SaveLogic.slot_path(slot)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("[SaveManager] save_slot: could not open '%s' for writing" % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	get_node("/root/EventBus").game_saved.emit(slot)
	return true

## Reads and restores slot's save file into GameState/GameClock/Needs/the
## player node. Returns true on success, false if the slot is empty or its
## JSON/version is unreadable. Emits EventBus.game_loaded(slot) on success
## (NpcDirector and other listeners resync from it).
func load_slot(slot: int) -> bool:
	var path: String = SaveLogic.slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("[SaveManager] load_slot: '%s' is not valid JSON" % path)
		return false
	var data: Dictionary = SaveLogic.migrate(parsed as Dictionary)
	if data.is_empty():
		return false
	_apply_snapshot(data)
	get_node("/root/EventBus").game_loaded.emit(slot)
	return true

## Returns {"day": int, "time": String} for slot's save, or {} if the slot is
## empty/unreadable (used by the save menu to show a one-line summary per row).
func slot_info(slot: int) -> Dictionary:
	var path: String = SaveLogic.slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var clock: Dictionary = (parsed as Dictionary).get("clock", {})
	return {"day": int(clock.get("day", 0)), "time": String(clock.get("time", ""))}

## Returns whether slot has a save file on disk.
func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(SaveLogic.slot_path(slot))

## Public wrapper around _build_snapshot(), for callers outside the save
## pipeline that need the full current-state Dictionary without writing it to
## a slot (BugReport's F8 dump, Step 20 plan).
func snapshot() -> Dictionary:
	return _build_snapshot()

## Returns the most recent save timestamp across every manual slot plus the
## autosave slot ("" if none have ever been saved), by comparing each slot
## file's `saved_at` (Unix time, stamped by save_slot). Used by MainMenu's
## Continue button (Step 20 Decision 4: newest of autosave/manual by timestamp).
func newest_slot() -> int:
	var best_slot: int = -1
	var best_time: float = -1.0
	for slot in _all_slots():
		var path: String = SaveLogic.slot_path(slot)
		if not FileAccess.file_exists(path):
			continue
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		var text: String = file.get_as_text()
		file.close()
		var parsed: Variant = JSON.parse_string(text)
		if not (parsed is Dictionary):
			continue
		var saved_at: float = float((parsed as Dictionary).get("saved_at", 0.0))
		if saved_at > best_time:
			best_time = saved_at
			best_slot = slot
	return best_slot

## Returns whether any manual slot or the autosave slot has a save file.
func has_any_slot() -> bool:
	for slot in _all_slots():
		if has_slot(slot):
			return true
	return false

## Every slot index MainMenu's Continue considers: manual slots 1..SLOT_COUNT
## plus AUTOSAVE_SLOT.
func _all_slots() -> Array:
	var slots: Array = [AUTOSAVE_SLOT]
	for slot in range(1, SLOT_COUNT + 1):
		slots.append(slot)
	return slots

## Returns pending_load_slot and resets it to -1 (one-shot consume; the
## gameplay scene's own _ready() calls this, Step 20).
func consume_pending_load_slot() -> int:
	var slot: int = pending_load_slot
	pending_load_slot = -1
	return slot

## Assembles the full save Dictionary: GameState's portion (GameState.to_save)
## plus clock/needs/player position and each tracked NPC's live location
## (write-only; read from NpcDirector's resolved block, never restored on load).
func _build_snapshot() -> Dictionary:
	var state: Node = get_node("/root/GameState")
	var clock: Node = get_node("/root/GameClock")
	var needs: Node = get_node("/root/Needs")
	var data: Dictionary = state.to_save()

	var date: Dictionary = ClockMath.date_from_day(clock.get_day_index(), clock.tuning.start_month, clock.tuning.start_day)
	var season_key: String = ClockMath.season(int(date.get("month", 1)), int(date.get("day", 1)))
	data["clock"] = {
		"day": clock.get_day_index(),
		"time": ClockMath.format_hhmm(clock.get_minute_of_day()),
		"season": season_key.trim_prefix("season."),
		"day_type": clock.get_day_type(),
		"total_minutes": clock.total_minutes,
		"forced_day_type": clock.forced_day_type,
	}

	var needs_values: Dictionary = {}
	for need_id_variant in needs.values.keys():
		needs_values[String(need_id_variant)] = float(needs.values[need_id_variant])
	var player: Dictionary = data["player"]
	player["needs"] = needs_values
	var player_node: Node = get_tree().get_first_node_in_group("player")
	if player_node != null:
		var pos: Vector3 = (player_node as Node3D).global_position
		player["position"] = {"x": pos.x, "y": pos.y, "z": pos.z}
	data["player"] = player

	var npcs: Dictionary = data.get("npcs", {})
	var npc_director: Node = get_node("/root/NpcDirector")
	for npc_id_variant in npcs.keys():
		var npc_id: String = String(npc_id_variant)
		var entry: Dictionary = npcs[npc_id]
		entry["location"] = npc_director.get_npc_location(npc_id)
		npcs[npc_id] = entry
	data["npcs"] = npcs
	return data

## Restores GameState, clock, needs and player position from an already-
## migrated save Dictionary, per the Step 19 plan's load order: GameState.reset()
## first so from_save starts from a clean slate, then from_save, then
## clock/needs/position. NpcDirector's game_loaded handler (connected to
## EventBus.game_loaded, emitted by the caller after this returns) does the
## schedule/spawn resync afterwards.
func _apply_snapshot(data: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	state.from_save(data)

	var clock: Node = get_node("/root/GameClock")
	var clock_data: Dictionary = data.get("clock", {})
	clock.force_day_type(String(clock_data.get("forced_day_type", "")))
	clock.set_total_minutes(int(clock_data.get("total_minutes", 0)))

	var needs: Node = get_node("/root/Needs")
	var player: Dictionary = data.get("player", {})
	needs.set_values(player.get("needs", {}))

	var player_node: Node = get_tree().get_first_node_in_group("player")
	var position_data: Dictionary = player.get("position", {})
	if player_node != null and not position_data.is_empty():
		(player_node as Node3D).global_position = Vector3(
			float(position_data.get("x", 0.0)),
			float(position_data.get("y", 0.0)),
			float(position_data.get("z", 0.0))
		)
