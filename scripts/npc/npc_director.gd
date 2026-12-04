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

## Spawn/snap tuning (min_distance_from_player); loaded from
## resources/npc_spawn_tuning.tres if not assigned in the editor.
@export var spawn_tuning: NpcSpawnTuning

## District currently fully simulated (its NPCs walk); others track their
## expected location only, snapping into place when activated.
var active_district: String = "tabing_ilog"

## npc_id (String) -> NpcCharacter, populated by spawn_district().
var _npcs: Dictionary = {}
## Root node passed to the last spawn_district() call, reused by
## _spawn_one_if_needed() to add a newly-active/spawned NPC at runtime
## (data_templates.md section 2 `spawn_npc`/`set_npc_state`).
var _root: Node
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
	event_bus.npc_state_changed.connect(_on_npc_state_changed)
	event_bus.npc_spawned.connect(_on_npc_spawned)
	event_bus.npc_home_changed.connect(_on_npc_home_changed)
	event_bus.location_entered.connect(_on_location_entered_for_discovery)
	event_bus.quest_state_changed.connect(_on_quest_state_changed_for_favor)
	event_bus.game_loaded.connect(_on_game_loaded)

## Instantiates every data/npcs NPC whose home_location belongs to
## district_id as a child of root, at its current expected block location
## (snapped, not walked), and starts tracking it. Despawns any previously
## tracked NPCs of district_id first, so calling this again for the same
## district (e.g. a scene reload) doesn't accumulate stale NpcCharacter
## references. Call once per district scene, after the district's navmesh
## sync wait (locations-anchors.md risk).
func spawn_district(root: Node, district_id: String) -> void:
	_root = root
	_despawn_district(district_id)
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_state: Node = get_node("/root/GameState")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if npc_district(npc_id) != district_id:
			continue
		if game_state.get_npc_state(npc_id) != "active":
			continue
		var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
		var npc: NpcCharacter = NpcCharacterScene.instantiate()
		npc.name = npc_id
		root.add_child(npc)
		npc.set_display_name(String(npc_data.get("display_name", npc_id)))
		npc.set_npc_id(npc_id)
		npc.set_faction_color(String(npc_data.get("faction", "")))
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

## Handler for EventBus.game_loaded (SaveManager.load_slot, Step 19):
## despawns every currently-tracked NPC (whatever was true before the load)
## and respawns every now-"active" NPC fresh under `_root`, snapping each
## into its freshly-resolved block (data_templates.md section 15: "schedules,
## NPC positions and quest states must resume correctly"). No-op if no
## spawn_district() root is known yet.
func _on_game_loaded(_slot: int) -> void:
	if _root == null or not is_instance_valid(_root):
		return
	for npc_id_variant in _npcs.keys().duplicate():
		_despawn_one(String(npc_id_variant))
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_state: Node = get_node("/root/GameState")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if game_state.get_npc_state(npc_id) != "active":
			continue
		var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
		if npc_data.is_empty():
			continue
		var npc: NpcCharacter = NpcCharacterScene.instantiate()
		npc.name = npc_id
		_root.add_child(npc)
		npc.set_display_name(String(npc_data.get("display_name", npc_id)))
		npc.set_npc_id(npc_id)
		npc.set_faction_color(String(npc_data.get("faction", "")))
		_npcs[npc_id] = npc
		_update_npc(npc_id, true)

## Returns npc_id's current resolved block location id ("" if not tracked),
## used by SaveManager to fill in the write-only npcs.<id>.location save field.
func get_npc_location(npc_id: String) -> String:
	return String((_current_block.get(npc_id, {}) as Dictionary).get("location", ""))

## Returns the district id that npc_id currently belongs to: its
## GameState.get_npc_home override (data_templates.md section 2
## `move_npc_home`) if set, otherwise its data's home_location ("" if neither
## resolves to a known data/locations district file entry).
func npc_district(npc_id: String) -> String:
	var data_registry: Node = get_node("/root/DataRegistry")
	var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
	var home_override: String = get_node("/root/GameState").get_npc_home(npc_id)
	var location_id: String = home_override if not home_override.is_empty() else String(npc_data.get("home_location", ""))
	return _district_for_location(location_id)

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

## Handler for EventBus.npc_state_changed: spawns npc_id if it just became
## active (and belongs to a currently-tracked district/was already spawned),
## or despawns it otherwise (data_templates.md section 2 `set_npc_state`).
func _on_npc_state_changed(npc_id: String, state: String) -> void:
	if state == "active":
		_spawn_one_if_needed(npc_id)
	else:
		_despawn_one(npc_id)

## Handler for EventBus.npc_spawned (data_templates.md section 2
## `spawn_npc`): GameState.spawn_npc already set the new NPC's state to
## "active" (which also fires npc_state_changed above), so this only needs to
## catch a double-emit edge case defensively; _spawn_one_if_needed is a no-op
## if npc_id is already tracked.
func _on_npc_spawned(npc_id: String) -> void:
	_spawn_one_if_needed(npc_id)

## Handler for EventBus.npc_home_changed (data_templates.md section 2
## `move_npc_home`): npc_id's district may have changed, so despawn it from
## wherever it was tracked and let _spawn_one_if_needed re-add it under its
## new district if that NPC is active.
func _on_npc_home_changed(npc_id: String, _location_id: String) -> void:
	_despawn_one(npc_id)
	_spawn_one_if_needed(npc_id)

## Instantiates and tracks npc_id if it isn't already tracked, is currently
## "active" (GameState.get_npc_state), and a spawn_district() root is known.
## No-op (not an error) if any of those don't hold yet.
func _spawn_one_if_needed(npc_id: String) -> void:
	if _npcs.has(npc_id) or _root == null or not is_instance_valid(_root):
		return
	if get_node("/root/GameState").get_npc_state(npc_id) != "active":
		return
	var data_registry: Node = get_node("/root/DataRegistry")
	var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
	if npc_data.is_empty():
		return
	var npc: NpcCharacter = NpcCharacterScene.instantiate()
	npc.name = npc_id
	_root.add_child(npc)
	npc.set_display_name(String(npc_data.get("display_name", npc_id)))
	npc.set_npc_id(npc_id)
	npc.set_faction_color(String(npc_data.get("faction", "")))
	_npcs[npc_id] = npc
	_update_npc(npc_id, true)

## Frees and un-tracks npc_id (no-op if it isn't currently tracked).
func _despawn_one(npc_id: String) -> void:
	var npc_variant: Variant = _npcs.get(npc_id)
	if is_instance_valid(npc_variant):
		(npc_variant as Node).queue_free()
	_npcs.erase(npc_id)
	_current_block.erase(npc_id)

## Handler for EventBus.location_entered (data_templates.md section 3.1
## discoverable NPC): for every currently-"hidden" NPC with a `discovery`
## field whose DiscoveryLogic.should_reveal now passes for location_id and
## hasn't already revealed (GameState flag "discovered_<npc_id>", reused so
## no new save field is needed), sets it "active" and runs its
## `reveal_effect` exactly once.
func _on_location_entered_for_discovery(location_id: String) -> void:
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_state: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var matcher: Callable = Callable(evaluator, "evaluate")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if game_state.get_npc_state(npc_id) != "hidden":
			continue
		var discovered_flag: String = "discovered_%s" % npc_id
		if game_state.has_flag(discovered_flag):
			continue
		var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
		if not DiscoveryLogic.should_reveal(npc_data, location_id, matcher):
			continue
		game_state.set_flag(discovered_flag)
		game_state.set_npc_state(npc_id, "active")
		get_node("/root/EffectRunner").run((npc_data.get("discovery", {}) as Dictionary).get("reveal_effect", []))

## Handler for EventBus.quest_state_changed (data_templates.md section 3.1
## discoverable NPC `unlock_on_favor`): once a quest/web id it points to
## reaches "done", runs every such NPC's `unlock_on_favor.reward` exactly once
## (GameState flag "favor_done_<npc_id>", same reused-flag pattern as discovery).
func _on_quest_state_changed_for_favor(quest_id: String, state: String) -> void:
	if state != "done":
		return
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_state: Node = get_node("/root/GameState")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		var npc_data: Dictionary = data_registry.get_entry("npcs", npc_id)
		var unlock_on_favor: Dictionary = npc_data.get("unlock_on_favor", {})
		if unlock_on_favor.is_empty() or String(unlock_on_favor.get("quest", "")) != quest_id:
			continue
		var favor_flag: String = "favor_done_%s" % npc_id
		if game_state.has_flag(favor_flag):
			continue
		game_state.set_flag(favor_flag)
		get_node("/root/EffectRunner").run(unlock_on_favor.get("reward", []))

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
	anchor_pos = _spread_around_anchor(npc, npc_id, location_id, anchor_pos)
	anchor_pos = _avoid_player_overlap(npc, anchor_pos)
	if force_snap or _pending_minute_count > snap_threshold_minutes:
		npc.snap_to(anchor_pos)
	else:
		npc.set_target(anchor_pos)

## Spreads npc_id into an evenly spaced ring (NpcAnchorSpread.resolve_offset_position,
## radius spawn_tuning.anchor_spread_radius) around anchor_pos with every other
## currently-tracked, active_district NPC whose resolved block is also
## location_id, then re-snaps the result onto npc's navigation map (Step 21
## bug: several NPCs sharing a schedule location all converged on its single
## anchor point). The group (and so npc_id's index/slice within it) is
## resolved from _current_block, which this call's caller has just updated
## for npc_id itself.
func _spread_around_anchor(npc: NpcCharacter, npc_id: String, location_id: String, anchor_pos: Vector3) -> Vector3:
	if spawn_tuning == null:
		spawn_tuning = load("res://resources/npc_spawn_tuning.tres") as NpcSpawnTuning
	var group: Array[String] = []
	for other_id_variant in _current_block.keys():
		var other_id: String = String(other_id_variant)
		if String((_current_block[other_id] as Dictionary).get("location", "")) != location_id:
			continue
		if npc_district(other_id) != active_district:
			continue
		group.append(other_id)
	if not group.has(npc_id):
		group.append(npc_id)
	group.sort()
	var index_in_group: int = group.find(npc_id)
	var spread_pos: Vector3 = NpcAnchorSpread.resolve_offset_position(anchor_pos, index_in_group, group.size(), spawn_tuning.anchor_spread_radius)
	if spread_pos == anchor_pos:
		return anchor_pos
	var map_rid: RID = npc.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(map_rid, spread_pos)

## Pushes anchor_pos away from the player (NpcSpawnGuard.resolve_safe_position)
## when it would land within spawn_tuning.min_distance_from_player, then
## re-snaps the pushed position onto npc's navigation map (Step 21 bug: an
## NPC's resolved anchor landed on the player's exact spawn position). No-op
## if there is no player in the scene yet.
func _avoid_player_overlap(npc: NpcCharacter, anchor_pos: Vector3) -> Vector3:
	if spawn_tuning == null:
		spawn_tuning = load("res://resources/npc_spawn_tuning.tres") as NpcSpawnTuning
	var player: Node = npc.get_tree().get_first_node_in_group("player")
	if player == null:
		return anchor_pos
	var player_pos: Vector3 = (player as Node3D).global_position
	var safe_pos: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, spawn_tuning.min_distance_from_player)
	if safe_pos == anchor_pos:
		return anchor_pos
	var map_rid: RID = npc.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(map_rid, safe_pos)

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
