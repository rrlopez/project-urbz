extends GutTest
## Dedicated override-resolution tests (priority wins, unmatched not applied,
## replace vs add) using a real ConditionEvaluator-shaped matcher Callable
## over a flag set in GameState, per npc-schedules.md's required tests.

var _game_state: Node

func before_each() -> void:
	_game_state = get_node("/root/GameState")
	_game_state.reset()

func after_each() -> void:
	_game_state.reset()

func _matcher(cond: Variant) -> bool:
	return get_node("/root/ConditionEvaluator").evaluate(cond)

func test_replace_day_type_fully_replaces_base_blocks() -> void:
	_game_state.set_flag("flood_warning", true)
	var npc: Dictionary = {
		"schedules": {"typhoon_warning": [{"from": "00:00", "to": "24:00", "location": "sari_sari_store", "activity": "tend_store"}]},
		"schedule_overrides": [
			{"id": "avoid_flood", "when": {"flag": "flood_warning"}, "priority": 20,
				"replace_day_type": "typhoon_warning",
				"blocks": [{"from": "00:00", "to": "24:00", "location": "barangay_hall", "activity": "help_evacuees"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "typhoon_warning", _matcher)
	assert_eq(blocks.size(), 1)
	assert_eq(blocks[0].location, "barangay_hall")

func test_add_blocks_layers_on_top_of_base_weekday() -> void:
	_game_state.set_flag("store_saved", true)
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "sari_sari_store", "activity": "tend_store"}]},
		"schedule_overrides": [
			{"id": "late_night_open", "when": {"flag": "store_saved"}, "priority": 10,
				"add_blocks": [{"day_type": "weekday", "from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _matcher)
	assert_eq(blocks.size(), 2)
	assert_eq(ScheduleResolver.active_block(blocks, ScheduleResolver.parse_hhmm("19:00")).activity, "late_night_open")
	assert_eq(ScheduleResolver.active_block(blocks, ScheduleResolver.parse_hhmm("10:00")).activity, "tend_store")

func test_unmatched_overrides_blocks_are_not_applied() -> void:
	# store_saved is left false: the override's `when` does not match.
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "sari_sari_store", "activity": "tend_store"}]},
		"schedule_overrides": [
			{"id": "late_night_open", "when": {"flag": "store_saved"}, "priority": 10,
				"add_blocks": [{"day_type": "weekday", "from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _matcher)
	assert_eq(blocks.size(), 1)
	assert_eq(ScheduleResolver.active_block(blocks, ScheduleResolver.parse_hhmm("19:00")).activity, "tend_store")

func test_higher_priority_matching_override_wins_over_lower() -> void:
	_game_state.set_flag("a", true)
	_game_state.set_flag("b", true)
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "low", "when": {"flag": "a"}, "priority": 1, "replace_day_type": "weekday",
				"blocks": [{"from": "00:00", "to": "24:00", "location": "low_place"}]},
			{"id": "high", "when": {"flag": "b"}, "priority": 10, "replace_day_type": "weekday",
				"blocks": [{"from": "00:00", "to": "24:00", "location": "high_place"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _matcher)
	assert_eq(blocks[0].location, "high_place")
