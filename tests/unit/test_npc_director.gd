extends GutTest
## Loads the real tabing_ilog_test district scene (real data/npcs + real
## navmesh) ONCE for the whole script (before_all), and exercises a fresh
## NpcDirectorAutoload instance against it per test (cheap: no re-bake), so
## the real singleton's state (listening on the same EventBus) is untouched
## (same pattern as test_game_clock.gd's fresh GameClockAutoload). The real
## GameClock autoload is paused for the duration so its own per-frame ticking
## doesn't race the scene/director teardown between tests. Reusing one baked
## scene (instead of reloading+rebaking per test) avoids contending with every
## other test script's scene for the one process-wide default navigation map,
## which went intermittently flaky once Step 21 added more building geometry.

var _scene: Node3D
var _director: NpcDirectorAutoload
var _original_total_minutes: int
var _original_paused: bool

func before_all() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	for _i in range(1050):
		await get_tree().process_frame
	# The scene's own _ready() (tabing_ilog_test.gd) already called the REAL
	# /root/NpcDirector singleton's spawn_district, spawning its own set of
	# NpcCharacters into Npcs under the real autoload's own bookkeeping. Each
	# test below uses its own fresh, local NpcDirectorAutoload instead (so the
	# real singleton's state stays untouched) - despawn the real autoload's
	# set now so it isn't left stray, and so its _npcs dict doesn't keep
	# invalid references once a later test frees these nodes.
	get_node("/root/NpcDirector")._despawn_district("tabing_ilog")

func after_all() -> void:
	# queue_free() only defers the actual removal; some of _scene's own child
	# nodes (e.g. the Kuwaderno UI panel) stay connected to real autoload
	# signals (GameState, EventBus) in the window before that removal finishes,
	# and the very next test script's before_each can fire one of those
	# signals immediately, hitting a handler on a node that's mid-teardown
	# ("outside the active scene tree"). Wait for the free to actually happen.
	_scene.queue_free()
	for _i in range(5):
		await get_tree().process_frame

func before_each() -> void:
	var game_clock: Node = get_node("/root/GameClock")
	_original_paused = game_clock.paused
	_original_total_minutes = game_clock.total_minutes
	game_clock.paused = true

	_director = NpcDirectorAutoload.new()
	add_child_autofree(_director)
	_director.spawn_district(_scene.get_node("Npcs"), "tabing_ilog")

func after_each() -> void:
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.total_minutes = _original_total_minutes
	game_clock.force_day_type("")
	game_clock.paused = _original_paused
	get_node("/root/GameState").reset()
	(get_tree().get_first_node_in_group("player") as Node3D).global_position = Vector3.ZERO
	# _director (fresh per test) only tracks spawned NpcCharacters in its own
	# _npcs dict; the nodes themselves are children of the shared, persistent
	# Npcs node (spawn_district's `root` argument), so they must be freed here
	# directly (only the ones THIS test's director actually spawned) or they'd
	# pile up (and collide on name) across tests.
	for npc_variant in _director._npcs.values():
		if is_instance_valid(npc_variant):
			(npc_variant as Node).free()

func test_spawn_district_creates_one_npc_per_active_data_file() -> void:
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_state: Node = get_node("/root/GameState")
	var expected_count: int = 0
	for npc_id_variant in data_registry.get_ids("npcs"):
		if game_state.get_npc_state(String(npc_id_variant)) == "active":
			expected_count += 1
	assert_eq(_director._npcs.size(), expected_count)

func test_npc_district_resolves_from_home_location() -> void:
	assert_eq(_director.npc_district("lola_pacing"), "tabing_ilog")
	assert_eq(_director.npc_district("does_not_exist"), "")

## Step 21 bug: an NPC's resolved schedule anchor landed on the player's exact
## spawn position. Puts the player right on ka_dencio's basketball_court
## anchor, then snaps ka_dencio there, and checks he's pushed to at least
## min_distance_from_player away instead of overlapping.
func test_snapped_npc_keeps_min_distance_from_the_player() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var anchor_pos: Vector3 = get_node("/root/LocationService").get_anchor_position("basketball_court", "center")
	player.global_position = anchor_pos
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.total_minutes = 6 * 60 # ka_dencio at basketball_court
	_director._update_npc("ka_dencio", true)
	var npc: NpcCharacter = _director._npcs["ka_dencio"]
	var min_distance: float = _director.spawn_tuning.min_distance_from_player
	assert_true(npc.global_position.distance_to(player.global_position) >= min_distance - 0.01)

## Step 21 bug: several NPCs sharing a schedule location (the Barangay Meeting
## convening at basketball_court) all converged on its single anchor point.
## Forces ka_dencio, kapitan_gar and vergara_rep's real "barangay_meeting_convene"
## override active at once, snaps all three, and checks every pair ends at
## least 0.5m apart.
func test_npcs_sharing_an_anchor_end_up_at_least_half_a_meter_apart() -> void:
	var game_state: Node = get_node("/root/GameState")
	var game_clock: Node = get_node("/root/GameClock")
	var npc_ids: Array[String] = ["ka_dencio", "kapitan_gar", "vergara_rep"]
	for npc_id in npc_ids:
		game_state.add_schedule_override(npc_id, "barangay_meeting_convene")
	game_clock.total_minutes = 18 * 60 # weekday 18:00, inside the override's 18:00-20:00 window
	for npc_id in npc_ids:
		_director._update_npc(npc_id, true)
	for a in npc_ids:
		for b in npc_ids:
			if a == b:
				continue
			var pos_a: Vector3 = (_director._npcs[a] as NpcCharacter).global_position
			var pos_b: Vector3 = (_director._npcs[b] as NpcCharacter).global_position
			assert_true(pos_a.distance_to(pos_b) >= 0.5, "%s vs %s too close" % [a, b])

func test_npc_block_changed_emitted_when_active_block_changes() -> void:
	watch_signals(get_node("/root/EventBus"))
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.total_minutes = 6 * 60 # Day 1 = Monday = weekday; ka_dencio sweeps the court
	_director._update_npc("ka_dencio", false)
	game_clock.total_minutes = 12 * 60 # ka_dencio breaks for lunch at the store
	_director._update_npc("ka_dencio", false)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "npc_block_changed", ["ka_dencio", "sari_sari_store", "lunch"])

func test_many_minute_changed_calls_without_a_frame_snap_the_active_npc() -> void:
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.total_minutes = 6 * 60 # ka_dencio at basketball_court
	for _i in range(6):
		_director._on_minute_changed(0)
	game_clock.total_minutes = 12 * 60 # ka_dencio's expected location is now sari_sari_store
	_director._on_minute_changed(0) # 7th call since the last _process flush: over the snap threshold

	var ka_dencio: NpcCharacter = _director._npcs["ka_dencio"]
	var expected: Vector3 = get_node("/root/LocationService").get_anchor_position("sari_sari_store")
	# Loose tolerance: several other NPCs also break for lunch at sari_sari_store,
	# so NpcAnchorSpread can place ka_dencio up to anchor_spread_radius away from
	# the exact anchor point.
	assert_almost_eq(ka_dencio.global_position.x, expected.x, 1.5)
	assert_almost_eq(ka_dencio.global_position.z, expected.z, 1.5)

func test_inactive_district_npc_is_not_moved_until_reactivated() -> void:
	_director.set_active_district("some_other_district")
	var game_clock: Node = get_node("/root/GameClock")
	game_clock.total_minutes = 12 * 60
	_director._update_npc("ka_dencio", false) # inactive: expected location tracked, no movement attempted

	_director.set_active_district("tabing_ilog") # reactivation forces a snap
	var ka_dencio: NpcCharacter = _director._npcs["ka_dencio"]
	var expected: Vector3 = get_node("/root/LocationService").get_anchor_position("sari_sari_store")
	# Loose tolerance: several other NPCs also break for lunch at sari_sari_store,
	# so NpcAnchorSpread can place ka_dencio up to anchor_spread_radius away from
	# the exact anchor point.
	assert_almost_eq(ka_dencio.global_position.x, expected.x, 1.5)
	assert_almost_eq(ka_dencio.global_position.z, expected.z, 1.5)

func test_npc_state_changed_to_non_active_despawns_the_npc() -> void:
	assert_true(_director._npcs.has("lola_pacing"))
	get_node("/root/GameState").set_npc_state("lola_pacing", "hidden")
	assert_false(_director._npcs.has("lola_pacing"))

func test_npc_state_changed_back_to_active_respawns_the_npc() -> void:
	var game_state: Node = get_node("/root/GameState")
	game_state.set_npc_state("lola_pacing", "hidden")
	assert_false(_director._npcs.has("lola_pacing"))
	game_state.set_npc_state("lola_pacing", "active")
	assert_true(_director._npcs.has("lola_pacing"))

func test_spawn_npc_adds_a_tracked_npc_character() -> void:
	get_node("/root/DataRegistry").load_all()
	assert_false(_director._npcs.has("migrant_family_a"))
	get_node("/root/GameState").spawn_npc("migrant_family_a")
	assert_true(_director._npcs.has("migrant_family_a"))

## Step 21 bug: rex_matibag and clerk_ningning's home_location anchors
## resolved to Vector3.INF (no LocationArea/Marker3D in the scene for their
## Step 13 locations), so _update_npc returned early and left them at their
## spawn-default position, which coincided with the player's spawn point.
## With the missing anchors added, every just-spawned NPC should be at least
## spawn_tuning.min_distance_from_player away from the player's start.
func test_every_spawned_npc_starts_at_least_min_distance_from_the_player() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var min_distance: float = _director.spawn_tuning.min_distance_from_player
	for npc_variant in _director._npcs.values():
		var npc: NpcCharacter = npc_variant
		assert_true(npc.global_position.distance_to(player.global_position) >= min_distance - 0.01, "%s started too close to the player" % npc.name)

## Step 21 bug: the two NPCs appeared to "follow" the player because they
## were frozen at the player's exact spawn coordinate. Confirms no NPC's
## position is actually linked to the player's: moving the player does not
## move any tracked NPC.
func test_moving_the_player_does_not_move_any_npc() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var before: Dictionary = {}
	for npc_id_variant in _director._npcs.keys():
		var npc: NpcCharacter = _director._npcs[npc_id_variant]
		before[npc_id_variant] = npc.global_position
	player.global_position += Vector3(10, 0, 10)
	for npc_id_variant in _director._npcs.keys():
		var npc: NpcCharacter = _director._npcs[npc_id_variant]
		assert_eq(npc.global_position, before[npc_id_variant], "%s moved when only the player moved" % npc_id_variant)

func test_debug_npc_activity_toggled_shows_and_hides_activity_labels() -> void:
	var ka_dencio: NpcCharacter = _director._npcs["ka_dencio"]
	assert_false(ka_dencio.get_node("ActivityLabel3D").visible)
	get_node("/root/EventBus").debug_npc_activity_toggled.emit(true)
	assert_true(ka_dencio.get_node("ActivityLabel3D").visible)
	get_node("/root/EventBus").debug_npc_activity_toggled.emit(false)
	assert_false(ka_dencio.get_node("ActivityLabel3D").visible)
