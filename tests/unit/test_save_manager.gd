extends GutTest
## Exercises the real SaveManager/GameState/GameClock/Needs/NpcDirector
## singletons against a fresh district scene instance (same pattern as
## test_npc_director.gd), since SaveManager reads/writes through them by
## autoload name. Uses high slot numbers that don't collide with the manual
## slots a real player would use, and deletes its save files afterward.

const TEST_SLOT: int = 91

var _scene: Node3D

func before_each() -> void:
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.paused = true
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	for _i in range(1050):
		await get_tree().process_frame
	get_node("/root/GameState").reset()

## queue_free() only defers removal: some of _scene's own child nodes (e.g.
## the Kuwaderno UI panel) stay connected to real autoload signals in the
## window before that removal finishes, and the very next test script's
## before_each can fire one of those signals immediately, hitting a handler
## on a node that's mid-teardown. Wait for the free to actually happen
## (also settles NavigationServer3D's shared default map before the next
## script's own bake).
func after_each() -> void:
	var path: String = SaveLogic.slot_path(TEST_SLOT)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_node("/root/GameState").reset()
	get_node("/root/GameClock").force_day_type("")
	_scene.queue_free()
	for _i in range(10):
		await get_tree().process_frame

func test_save_then_load_restores_quest_timer_override_rumor_and_npc_state() -> void:
	var state: Node = get_node("/root/GameState")
	var save_manager: Node = get_node("/root/SaveManager")
	var npc_director: Node = get_node("/root/NpcDirector")

	state.set_quest_state("web_act1_clearance", "active")
	state.quest_progress["web_act1_clearance"] = {"objective_index": 1}
	state.quest_timers.append({"quest_id": "web_act1_clearance", "timer_id": "t1", "start_day": 1})
	state.add_schedule_override("tonyo_bully", "plays_at_court")
	state.start_rumor("rumor_x")
	state.set_npc_state("lola_pacing", "hidden")
	state.spawn_npc("migrant_family_a")
	state.events_fired.append("barangay_meeting")

	assert_true(save_manager.save_slot(TEST_SLOT))

	state.reset()
	assert_eq(state.get_quest_state("web_act1_clearance"), "locked")

	assert_true(save_manager.load_slot(TEST_SLOT))

	assert_eq(state.get_quest_state("web_act1_clearance"), "active")
	assert_eq(state.quest_progress["web_act1_clearance"].objective_index, 1)
	assert_eq(state.quest_timers.size(), 1)
	assert_true((state.active_schedule_overrides.get("tonyo_bully", []) as Array).has("plays_at_court"))
	assert_true(bool(state.get_rumor_entry("rumor_x").get("believed", false)) == false)
	assert_eq(state.get_npc_state("lola_pacing"), "hidden")
	assert_true(state.is_spawned("migrant_family_a"))
	assert_true(state.events_fired.has("barangay_meeting"))

	# events_fired blocks a re-fire (EventRunner checks GameState.events_fired, Step 18).
	assert_true(state.events_fired.has("barangay_meeting"))

	# NpcDirector resyncs: lola_pacing (hidden) is despawned, migrant_family_a
	# (spawned, active) is tracked.
	assert_false(npc_director._npcs.has("lola_pacing"))
	assert_true(npc_director._npcs.has("migrant_family_a"))

func test_rng_roll_sequence_is_unaffected_by_save_then_load() -> void:
	var state: Node = get_node("/root/GameState")
	var save_manager: Node = get_node("/root/SaveManager")
	state.rng_seed = 42
	state.next_roll()
	save_manager.save_slot(TEST_SLOT)
	for _i in range(3):
		state.next_roll()
	var expected: float = state.next_roll()

	state.reset()
	save_manager.load_slot(TEST_SLOT)
	for _i in range(3):
		state.next_roll()
	var actual: float = state.next_roll()
	assert_eq(actual, expected)

func test_day_changed_writes_the_autosave_slot() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	var autosave_path: String = SaveLogic.slot_path(save_manager.autosave_slot())
	if FileAccess.file_exists(autosave_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(autosave_path))
	get_node("/root/EventBus").day_changed.emit(2)
	assert_true(FileAccess.file_exists(autosave_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(autosave_path))

func test_slot_info_is_empty_for_an_unsaved_slot() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	var unused_slot: int = 92
	var path: String = SaveLogic.slot_path(unused_slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_eq(save_manager.slot_info(unused_slot), {})
	assert_false(save_manager.has_slot(unused_slot))

func test_save_then_load_moves_player_position() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	var player: Node3D = _scene.get_node("Player")
	player.global_position = Vector3(5.0, 0.0, 3.0)
	save_manager.save_slot(TEST_SLOT)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	save_manager.load_slot(TEST_SLOT)
	assert_almost_eq(player.global_position.x, 5.0, 0.01)
	assert_almost_eq(player.global_position.z, 3.0, 0.01)
