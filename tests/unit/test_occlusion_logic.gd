extends GutTest
## Pure OcclusionLogic math (step-21A-plan task 3): nearest-N target
## selection, ref-count tally across targets, and fade/hold-timer stepping.

func test_select_targets_always_includes_player() -> void:
	var ids: Array = OcclusionLogic.select_targets("player", Vector3.ZERO, "", Vector3.ZERO, [], 3)
	assert_eq(ids, ["player"])

func test_select_targets_includes_distinct_focus() -> void:
	var ids: Array = OcclusionLogic.select_targets("player", Vector3.ZERO, "focus", Vector3(1, 0, 0), [], 3)
	assert_eq(ids, ["player", "focus"])

func test_select_targets_picks_nearest_n_npcs_in_distance_order() -> void:
	var npcs: Array = [
		{"id": "far", "position": Vector3(10, 0, 0)},
		{"id": "near", "position": Vector3(1, 0, 0)},
		{"id": "mid", "position": Vector3(5, 0, 0)},
	]
	var ids: Array = OcclusionLogic.select_targets("player", Vector3.ZERO, "", Vector3.ZERO, npcs, 2)
	assert_eq(ids, ["player", "near", "mid"])

func test_select_targets_excludes_focus_and_player_ids_from_npc_list() -> void:
	var npcs: Array = [
		{"id": "player", "position": Vector3(1, 0, 0)},
		{"id": "focus", "position": Vector3(2, 0, 0)},
		{"id": "other", "position": Vector3(3, 0, 0)},
	]
	var ids: Array = OcclusionLogic.select_targets("player", Vector3.ZERO, "focus", Vector3(2, 0, 0), npcs, 5)
	assert_eq(ids, ["player", "focus", "other"])

func test_update_counts_tallies_ref_count_across_two_targets() -> void:
	var hits: Dictionary = {
		"player": ["building_a"],
		"focus": ["building_a", "building_b"],
	}
	var counts: Dictionary = OcclusionLogic.update_counts({}, hits)
	assert_eq(counts.get("building_a"), 2)
	assert_eq(counts.get("building_b"), 1)

func test_update_counts_carries_over_prev_buildings_at_zero() -> void:
	var counts: Dictionary = OcclusionLogic.update_counts({"building_a": {}}, {})
	assert_eq(counts.get("building_a"), 0)

func test_step_fade_increments_toward_fade_alpha_while_occluded() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.fade_speed = 2.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 0.5
	var state: Dictionary = OcclusionLogic.step_fade({}, {"building_a": 1}, 0.1, tuning)
	assert_almost_eq(state["building_a"]["fade"], 0.2, 0.0001)

func test_step_fade_clamps_to_fade_alpha() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.fade_speed = 10.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 0.5
	var state: Dictionary = OcclusionLogic.step_fade({}, {"building_a": 1}, 5.0, tuning)
	assert_eq(state["building_a"]["fade"], 1.0)

func test_step_fade_only_unfades_once_ref_count_reaches_zero() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.fade_speed = 10.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 0.0
	var state: Dictionary = OcclusionLogic.step_fade({}, {"building_a": 1}, 1.0, tuning)
	assert_eq(state["building_a"]["fade"], 1.0)
	# Second target still occludes it: ref_count stays > 0, fade must not drop.
	state = OcclusionLogic.step_fade(state, {"building_a": 1}, 1.0, tuning)
	assert_eq(state["building_a"]["fade"], 1.0)
	# Both targets left: ref_count 0, no hold time, fade now steps down.
	state = OcclusionLogic.step_fade(state, {"building_a": 0}, 0.05, tuning)
	assert_almost_eq(state["building_a"]["fade"], 0.5, 0.0001)

func test_step_fade_hold_time_prevents_immediate_unfade() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.fade_speed = 10.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 1.0
	var state: Dictionary = OcclusionLogic.step_fade({}, {"building_a": 1}, 1.0, tuning)
	assert_eq(state["building_a"]["fade"], 1.0)
	# ref_count drops to 0, but hold_time (1.0) hasn't elapsed yet after 0.2s.
	state = OcclusionLogic.step_fade(state, {"building_a": 0}, 0.2, tuning)
	assert_eq(state["building_a"]["fade"], 1.0)

func test_step_fade_drops_building_once_fully_unfaded() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.fade_speed = 10.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 0.0
	var state: Dictionary = OcclusionLogic.step_fade({}, {"building_a": 1}, 1.0, tuning)
	state = OcclusionLogic.step_fade(state, {"building_a": 0}, 1.0, tuning)
	assert_false(state.has("building_a"))
