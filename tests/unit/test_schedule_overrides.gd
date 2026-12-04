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

func _matcher(cond: Variant, _override_id: String) -> bool:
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

## The real production matcher (NpcDirector._update_npc, step-14 plan): an
## override id force-activated via GameState.active_schedule_overrides matches
## regardless of (or absence of) its own `when`; otherwise it only matches if
## `when` is non-null and evaluates true.
func _forced_matcher(npc_id: String) -> Callable:
	var game_state: Node = _game_state
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	return func(when: Variant, override_id: String) -> bool:
		if (game_state.active_schedule_overrides.get(npc_id, []) as Array).has(override_id):
			return true
		if when == null:
			return false
		return evaluator.evaluate(when)

func test_override_with_no_when_never_auto_matches() -> void:
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "force_only", "priority": 5, "add_blocks": [{"day_type": "weekday", "from": "10:00", "to": "11:00", "location": "extra"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("someone"))
	assert_eq(blocks.size(), 1, "an override with no `when` must not auto-match")

func test_add_schedule_override_force_activates_a_when_less_override() -> void:
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "force_only", "priority": 5, "add_blocks": [{"day_type": "weekday", "from": "10:00", "to": "11:00", "location": "extra"}]},
		],
	}
	_game_state.add_schedule_override("someone", "force_only")
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("someone"))
	assert_eq(blocks.size(), 2, "the force-activated override's add_blocks must now apply")
	assert_eq(ScheduleResolver.active_block(blocks, ScheduleResolver.parse_hhmm("10:30")).location, "extra")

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

## tonyo_bully's weekday schedule resolves to the base "bully_smaller_kids"
## block at the court until `plays_at_court` is force-activated (step-14 plan).
func test_tonyo_bully_plays_at_court_once_force_activated() -> void:
	get_node("/root/DataRegistry").load_all()
	var npc: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", "tonyo_bully")
	var afternoon: int = ScheduleResolver.parse_hhmm("16:00")
	var before: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("tonyo_bully"))
	assert_eq(ScheduleResolver.active_block(before, afternoon).activity, "bully_smaller_kids")
	_game_state.add_schedule_override("tonyo_bully", "plays_at_court")
	var after: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("tonyo_bully"))
	assert_eq(ScheduleResolver.active_block(after, afternoon).activity, "play_pickup_game")

## teacher_maam_rosario's `court_patrol` override only applies once force-activated.
func test_teacher_court_patrol_once_force_activated() -> void:
	get_node("/root/DataRegistry").load_all()
	var npc: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", "teacher_maam_rosario")
	var afternoon: int = ScheduleResolver.parse_hhmm("15:30")
	var before: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("teacher_maam_rosario"))
	assert_eq(ScheduleResolver.active_block(before, afternoon).activity, "teach_class")
	_game_state.add_schedule_override("teacher_maam_rosario", "court_patrol")
	var after: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("teacher_maam_rosario"))
	assert_eq(ScheduleResolver.active_block(after, afternoon).activity, "patrol_court")

## jun_jun_pacheco's `plays_after_school` override only applies once force-activated.
func test_jun_jun_plays_after_school_once_force_activated() -> void:
	get_node("/root/DataRegistry").load_all()
	var npc: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", "jun_jun_pacheco")
	var evening: int = ScheduleResolver.parse_hhmm("18:30")
	var before: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("jun_jun_pacheco"))
	assert_eq(ScheduleResolver.active_block(before, evening).activity, "drive_route")
	_game_state.add_schedule_override("jun_jun_pacheco", "plays_after_school")
	var after: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _forced_matcher("jun_jun_pacheco"))
	assert_eq(ScheduleResolver.active_block(after, evening).activity, "cheer_at_court")
