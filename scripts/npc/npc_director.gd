class_name NpcDirectorAutoload
extends Node
## Autoload (registered as "NpcDirector", after LocationService in
## project.godot [autoload]). Spawns the data-driven NPCs for a district,
## recomputes each tracked NPC's active schedule block on every
## minute_changed/day_type_changed (ScheduleResolver + ConditionEvaluator),
## and walks/snaps the ones in active_district toward the resolved location's
## anchor. NPCs outside active_district only have their expected location
## tracked (npc_block_changed still fires), never moved, per
## npc-schedules.md's "only fully simulate NPCs in the active district" rule.

const NpcCharacterScene: PackedScene = preload("res://scenes/npc/npc.tscn")

## Threshold (in-game minutes received since the last _process flush) above
## which a recomputed block snaps the NPC instead of walking it, so a big
## clock jump doesn't visibly walk NPCs across the map. Placeholder export,
## tune later (open-questions.md Step 9 Q5).
@export var snap_threshold_minutes: int = 5

## District currently fully simulated (its NPCs walk); others track their
## expected location only, snapping into place when activated.
var active_district: String = "tabing_ilog"

## npc_id (String) -> NpcCharacter, populated by spawn_district().
var _npcs: Dictionary = {}
## npc_id (String) -> last resolved {"location": String, "activity": String}, so
## npc_block_changed only fires on an actual change.
var _current_block: Dictionary = {}
## Minutes received via _on_minute_changed since the last _process flush (burst
## counter: many calls with no frame in between means a clock jump).
var _pending_minute_count: int = 0

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.minute_changed.connect(_on_minute_changed)
	event_bus.day_type_changed.connect(_on_day_type_changed)
	event_bus.debug_npc_activity_toggled.connect(_on_debug_npc_activity_toggled)
	event_bus.npc_bark.connect(_on_npc_bark)
	event_bus.schedule_overrides_changed.connect(_on_schedule_overrides_changed)

## Instantiates every data/npcs NPC whose home_location belongs to
## district_id as a child of root, at its current expected block location
## (snapped, not walked), and starts tracking it. Despawns any previously
## tracked NPCs of district_id first, so calling this again for the same
## district (e.g. a scene reload) doesn't accumulate stale NpcCharacter
## references. Call once per district scene, after the district's navmesh
## sync wait (locations-anchors.md risk).
func spawn_district(root: Node, district_id: String) -> void:
	_despawn_district(district_id)
	var data_registry: Node = get_node("/root/DataRegistry")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if npc_district(npc_id) != district_id:
			continue
		var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
		var npc: NpcCharacter = NpcCharacterScene.instantiate()
		npc.name = npc_id
		root.add_child(npc)
		npc.set_display_name(String(npc_data.get("display_name", npc_id)))
		npc.set_npc_id(npc_id)
		_npcs[npc_id] = npc
		_update_npc(npc_id, true)

## Frees and un-tracks every currently-tracked NPC belonging to district_id
## (no-op for untracked/already-freed ones), so a repeated spawn_district for
## the same district starts clean.
func _despawn_district(district_id: String) -> void:
	for npc_id_variant in _npcs.keys().duplicate():
		var npc_id: String = String(npc_id_variant)
		if npc_district(npc_id) != district_id:
			continue
		var npc_variant: Variant = _npcs[npc_id]
		if is_instance_valid(npc_variant):
			(npc_variant as Node).queue_free()
		_npcs.erase(npc_id)
		_current_block.erase(npc_id)

## Returns the district id that npc_id's home_location belongs to ("" if the
## NPC or its home_location isn't found in any data/locations district file).
func npc_district(npc_id: String) -> String:
	var data_registry: Node = get_node("/root/DataRegistry")
	var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
	return _district_for_location(String(npc_data.get("home_location", "")))

## Sets active_district and immediately snaps every tracked NPC belonging to
## it to its current expected location (world-layout 4.1/4.2: NPCs snap into
## place on activation rather than walking from wherever they were left).
func set_active_district(district_id: String) -> void:
	active_district = district_id
	for npc_id in _npcs.keys():
		if npc_district(String(npc_id)) == district_id:
			_update_npc(String(npc_id), true)

## Handler for EventBus.minute_changed: recomputes every tracked NPC's active
## block. _pending_minute_count (reset each _process) counts how many minutes
## have arrived with no frame in between, so a clock jump (many minute_changed
## in one synchronous burst, per GameClock.jump_hours/jump_days) snaps instead
## of walking once the threshold is crossed.
func _on_minute_changed(_total_minutes: int) -> void:
	_pending_minute_count += 1
	for npc_id in _npcs.keys():
		_update_npc(String(npc_id), false)

func _process(_delta: float) -> void:
	_pending_minute_count = 0

## Handler for EventBus.day_type_changed: a day-type change can pick a
## different schedule/override even at the same minute, so recompute everyone.
func _on_day_type_changed(_day_type: String) -> void:
	for npc_id in _npcs.keys():
		_update_npc(String(npc_id), false)

## Handler for EventBus.debug_npc_activity_toggled: shows/hides every tracked
## NPC's floating activity Label3D.
func _on_debug_npc_activity_toggled(visible: bool) -> void:
	for npc_variant in _npcs.values():
		if is_instance_valid(npc_variant):
			(npc_variant as NpcCharacter).set_activity_label_visible(visible)

## Handler for EventBus.schedule_overrides_changed: a force-activated override
## can change npc_id's resolved block even if no other signal fired, so
## recompute just that one NPC.
func _on_schedule_overrides_changed(npc_id: String) -> void:
	_update_npc(npc_id, false)

## Handler for EventBus.npc_bark: shows the resolved bark line above npc_id's
## head for ~4s (Decision 4), if it's currently spawned (owns the NpcCharacter
## BarkDirector itself has no scene reference to).
func _on_npc_bark(npc_id: String, text_key: String) -> void:
	var npc_variant: Variant = _npcs.get(npc_id)
	if not is_instance_valid(npc_variant):
		return
	var npc: NpcCharacter = npc_variant
	npc.show_bark(ObjectLoader.get_text(text_key), 4.0)

## Recomputes npc_id's active schedule block for the current clock time,
## emits npc_block_changed on an actual change, and (only when npc_id belongs
## to active_district) moves its NpcCharacter: force_snap or a
## pending-minute-count burst over snap_threshold_minutes snaps instantly,
## otherwise it's handed a new walk target.
func _update_npc(npc_id: String, force_snap: bool) -> void:
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_clock: Node = get_node("/root/GameClock")
	var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
	var day_type: String = game_clock.get_day_type()
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var game_state: Node = get_node("/root/GameState")
	var matcher: Callable = func(when: Variant, override_id: String) -> bool:
		var forced: Array = game_state.active_schedule_overrides.get(npc_id, [])
		if forced.has(override_id):
			return true
		if when == null:
			return false
		return evaluator.evaluate(when)
	var blocks: Array = ScheduleResolver.resolve_blocks(npc_data, day_type, matcher)
	var block: Dictionary = ScheduleResolver.active_block(blocks, game_clock.get_minute_of_day())
	var location_id: String = String(block.get("location", npc_data.get("home_location", "")))
	var activity: String = String(block.get("activity", ""))

	var previous: Dictionary = _current_block.get(npc_id, {})
	var changed: bool = String(previous.get("location", "")) != location_id or String(previous.get("activity", "")) != activity
	_current_block[npc_id] = {"location": location_id, "activity": activity}
	if changed:
		get_node("/root/EventBus").npc_block_changed.emit(npc_id, location_id, activity)

	if not _npcs.has(npc_id):
		return
	var npc_variant: Variant = _npcs[npc_id]
	if not is_instance_valid(npc_variant):
		_npcs.erase(npc_id)
		return
	var npc: NpcCharacter = npc_variant
	npc.set_activity_text(ObjectLoader.get_text("activity.%s" % activity) if not activity.is_empty() else "")
	if npc_district(npc_id) != active_district:
		return
	var anchor_pos: Vector3 = get_node("/root/LocationService").get_anchor_position(location_id)
	if anchor_pos == Vector3.INF:
		return
	if force_snap or _pending_minute_count > snap_threshold_minutes:
		npc.snap_to(anchor_pos)
	else:
		npc.set_target(anchor_pos)

## Scans every data/locations district-wrapper entry (the file-stem-keyed
## entries with their own "locations" array) for one listing location_id, and
## returns its "district" field ("" if not found in any district file).
func _district_for_location(location_id: String) -> String:
	if location_id.is_empty():
		return ""
	var data_registry: Node = get_node("/root/DataRegistry")
	for wrapper_id in data_registry.get_ids("locations"):
		var wrapper: Dictionary = data_registry.get_entry("locations", String(wrapper_id))
		if not (wrapper.get("locations") is Array):
			continue
		for entry_variant in (wrapper["locations"] as Array):
			if entry_variant is Dictionary and String((entry_variant as Dictionary).get("id", "")) == location_id:
				return String(wrapper.get("district", ""))
	return ""
