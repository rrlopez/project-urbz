extends GutTest
## bullying_court side_quest: available_when gating (via arrival_first_week),
## each solution's requires/effects, the hidden solution's visibility, the
## fail_state -> followup_quest attempt, and the ripple firing once
## (step-14 plan Tests).

var _state: Node
var _runner: Node
var _event_bus: Node
var _clock: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_runner = get_node("/root/QuestRunner")
	_event_bus = get_node("/root/EventBus")
	_clock = get_node("/root/GameClock")
	_state.reset()
	_clock.total_minutes = 0
	_runner.recheck_all() # arrival_first_week (empty requires) locked -> available; reset() above wiped the data_loaded-time recheck

func after_each() -> void:
	var dialogue_runner: Node = get_node("/root/DialogueRunner")
	if bool(dialogue_runner.get("is_open")):
		dialogue_runner.end()
	_state.reset()

func test_locked_until_arrival_first_week_done() -> void:
	assert_eq(_state.get_quest_state("bullying_court"), "locked")

func test_becomes_available_once_arrival_first_week_completes() -> void:
	_clock.jump_days(2)
	assert_eq(_state.get_quest_state("arrival_first_week"), "done")
	assert_eq(_state.get_quest_state("bullying_court"), "available")

func test_talk_it_out_requires_trust_or_flag() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_event_bus.quest_choice_made.emit("bullying_court:talk_it_out")
	assert_eq(_state.get_quest_state("bullying_court"), "active", "requires unmet: solution should not apply")
	_state.add_trust(10)
	_event_bus.quest_choice_made.emit("bullying_court:talk_it_out")
	assert_eq(_state.get_quest_state("bullying_court"), "done")
	assert_true(_state.has_flag("court_peaceful"))
	assert_eq(_state.get_relationship("tonyo_bully"), 15)
	assert_eq(_state.trust, 13)

func test_involve_teacher_solution_has_no_requirement_and_applies_override() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_event_bus.quest_choice_made.emit("bullying_court:involve_teacher")
	assert_eq(_state.get_quest_state("bullying_court"), "done")
	assert_true(_state.has_flag("teacher_watching_court"))
	assert_true((_state.active_schedule_overrides.get("teacher_maam_rosario", []) as Array).has("court_patrol"))

func test_organize_older_kids_requires_residents_faction() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_event_bus.quest_choice_made.emit("bullying_court:organize_older_kids")
	assert_eq(_state.get_quest_state("bullying_court"), "active", "requires unmet: solution should not apply")
	_state.add_faction("residents", 10)
	_event_bus.quest_choice_made.emit("bullying_court:organize_older_kids")
	assert_eq(_state.get_quest_state("bullying_court"), "done")
	assert_true((_state.active_schedule_overrides.get("tonyo_bully", []) as Array).has("plays_at_court"))

func test_hidden_solution_not_pickable_until_flag_set() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_event_bus.quest_choice_made.emit("bullying_court:pick_a_side_badly")
	assert_eq(_state.get_quest_state("bullying_court"), "active", "hidden_until unmet: solution should not apply")
	_state.set_flag("player_tries_threatening_tonyo")
	_event_bus.quest_choice_made.emit("bullying_court:pick_a_side_badly")
	assert_eq(_state.get_quest_state("bullying_court"), "failed", "picking it sets court_tension_high, which is the fail_state condition")

func test_fail_state_warns_when_followup_quest_is_unknown_data() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_state.set_flag("player_tries_threatening_tonyo")
	_event_bus.quest_choice_made.emit("bullying_court:pick_a_side_badly")
	assert_eq(_state.get_quest_state("bullying_court"), "failed")
	assert_false(get_node("/root/DataRegistry").has_entry("quests", "court_gang_rumor"))

func test_ripple_fires_once_and_activates_jun_jun_override() -> void:
	_clock.jump_days(2)
	_runner.start_quest("bullying_court")
	_state.add_trust(10)
	_event_bus.quest_choice_made.emit("bullying_court:talk_it_out")
	assert_eq(_state.get_quest_state("bullying_court"), "done")
	assert_true((_state.active_schedule_overrides.get("jun_jun_pacheco", []) as Array).has("plays_after_school"))
	var fired_before: Array = (_state.side_quest_ripples_fired.get("bullying_court", []) as Array).duplicate()
	_runner.recheck_all()
	var fired_after: Array = _state.side_quest_ripples_fired.get("bullying_court", []) as Array
	assert_eq(fired_after, fired_before, "ripple must not fire a second time")
