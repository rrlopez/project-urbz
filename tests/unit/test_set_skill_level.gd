extends GutTest
## Unit tests for GameState.set_skill_level (Step 21 Mechanics Lab fix).

var _state: GameStateAutoload

func before_each() -> void:
	_state = GameStateAutoload.new()
	add_child_autofree(_state)

func test_set_skill_level_reaches_target() -> void:
	_state.set_skill_level("cooking", 5)
	var lvl: int = int((_state.skills.get("cooking", {"level": 0}) as Dictionary).get("level", 0))
	assert_eq(lvl, 5)

func test_set_skill_level_grants_gp_at_milestone_3() -> void:
	_state.set_skill_level("cooking", 3)
	assert_eq(_state.growth_points, 1)

func test_set_skill_level_level_5_emits_perk_choice_at_level_3() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_skill_level("cooking", 5)
	assert_signal_emitted(get_node("/root/EventBus"), "perk_choice_available")

func test_set_skill_level_respects_mentor_cap_at_6() -> void:
	_state.set_skill_level("cooking", 8)
	var lvl: int = int((_state.skills.get("cooking", {"level": 0}) as Dictionary).get("level", 0))
	assert_eq(lvl, 6)

func test_set_skill_level_with_mentor_exceeds_6() -> void:
	_state.mentor_unlocked["cooking"] = true
	_state.set_skill_level("cooking", 8)
	var lvl: int = int((_state.skills.get("cooking", {"level": 0}) as Dictionary).get("level", 0))
	assert_eq(lvl, 8)

func test_set_skill_level_down_resets_xp_and_no_events() -> void:
	_state.skills["cooking"] = {"level": 5, "xp": 200.0}
	watch_signals(get_node("/root/EventBus"))
	_state.set_skill_level("cooking", 2)
	var entry: Dictionary = _state.skills.get("cooking", {"level": 0, "xp": 0.0}) as Dictionary
	assert_eq(int(entry.get("level", 0)), 2)
	assert_almost_eq(float(entry.get("xp", 0.0)), 0.0, 0.001)
	assert_signal_not_emitted(get_node("/root/EventBus"), "perk_choice_available")

func test_set_skill_level_no_op_at_same_level() -> void:
	_state.skills["cooking"] = {"level": 3, "xp": 50.0}
	watch_signals(get_node("/root/EventBus"))
	_state.set_skill_level("cooking", 3)
	var xp: float = float((_state.skills.get("cooking", {"xp": 0.0}) as Dictionary).get("xp", 0.0))
	assert_almost_eq(xp, 50.0, 0.001)
	assert_signal_not_emitted(get_node("/root/EventBus"), "skill_level_up")
