extends GutTest
## EventRunnerAutoload + the barangay_meeting content end to end: trigger
## gating (quest done, weekday only), fires exactly once at 19:00, does not
## re-fire, and all three outcomes' visible consequences (step-18 plan task 3/7).

var _state: Node
var _clock: Node
var _dialogue: Node
var _event_bus: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_clock = get_node("/root/GameClock")
	_dialogue = get_node("/root/DialogueRunner")
	_event_bus = get_node("/root/EventBus")
	_state.reset()
	_clock.total_minutes = 0
	_clock.paused = false

func after_each() -> void:
	if bool(_dialogue.get("is_open")):
		_dialogue.end()
	_state.reset()
	_clock.force_day_type("")

## Chooses barangay_meeting's always-visible "just_listen" choice, wherever it
## lands in DialogueRunner's filtered _visible_choices (it's unconditional and
## listed last in data/dialogue/barangay_meeting.json, so DialogueLogic.visible_choices
## -- which preserves order -- always puts it last among whatever is visible).
func _choose_just_listen() -> void:
	_dialogue.continue_dialogue() # advance from the no-choices "opening" node to "choices"
	var visible: Array = _dialogue.get("_visible_choices")
	_dialogue.choose(visible.size() - 1)

## Forces weekday and advances the clock to exactly 19:00 (barangay_meeting's
## convene time), firing minute_changed for every minute in between.
func _advance_to_1900_weekday() -> void:
	_clock.force_day_type("weekday")
	var diff: int = (19 * 60 - int(_clock.get_minute_of_day()) + 1440) % 1440
	if diff == 0:
		diff = 1440
	_clock.advance_minutes(diff)

func test_does_not_fire_before_quest_done() -> void:
	_advance_to_1900_weekday()
	assert_false(_state.events_fired.has("barangay_meeting"))
	assert_false(_dialogue.is_open)

func test_does_not_fire_on_weekend_even_if_quest_done() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	_clock.force_day_type("weekend")
	_clock.advance_minutes((19 * 60 - int(_clock.get_minute_of_day()) + 1440) % 1440)
	assert_false(_state.events_fired.has("barangay_meeting"))

func test_fires_once_at_1900_weekday_once_quest_done() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	watch_signals(_event_bus)
	_advance_to_1900_weekday()
	assert_true(_state.events_fired.has("barangay_meeting"))
	assert_true(_dialogue.is_open)
	assert_signal_emitted_with_parameters(_event_bus, "scripted_event_started", ["barangay_meeting"])

func test_does_not_refire_the_next_day() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	_advance_to_1900_weekday()
	_choose_just_listen() # resolves chaos (default outcome)
	assert_false(_dialogue.is_open)
	_advance_to_1900_weekday()
	assert_false(_dialogue.is_open)
	assert_eq(_state.events_fired.count("barangay_meeting"), 1)

func test_chaos_outcome_is_the_default_fallback() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	watch_signals(_event_bus)
	_advance_to_1900_weekday()
	_choose_just_listen()
	assert_true(_state.has_flag("act2_path_chaos"))
	assert_true(_state.has_flag("barangay_meeting_done"))
	assert_eq(_state.get_npc_state("kapitan_gar"), "hidden")
	assert_false(_state.get_rumor_entry("rumor_meeting_brawl").is_empty())
	assert_signal_emitted_with_parameters(_event_bus, "scripted_event_resolved", ["barangay_meeting", "chaos"])

func test_community_resists_outcome_when_trust_is_high() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	_state.trust = 25
	var cohesion_before: float = _state.get_city("community_cohesion")
	var residents_before: int = _state.get_faction("residents")
	_advance_to_1900_weekday()
	_choose_just_listen()
	assert_true(_state.has_flag("act2_path_resistance"))
	assert_eq(_state.get_city("community_cohesion"), cohesion_before + 10.0)
	assert_eq(_state.get_faction("residents"), residents_before + 5)
	assert_true((_state.active_schedule_overrides.get("ka_dencio", []) as Array).has("organize_evenings"))

func test_deal_brokered_outcome_when_influence_is_high() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	_state.influence = 25
	var economic_before: float = _state.get_city("economic_health")
	var housing_before: float = _state.get_city("housing_security")
	_advance_to_1900_weekday()
	_choose_just_listen()
	assert_true(_state.has_flag("act2_path_deal"))
	assert_eq(_state.get_city("economic_health"), economic_before + 10.0)
	assert_eq(_state.get_city("housing_security"), housing_before - 10.0)
	assert_eq(_state.get_npc_home("vergara_rep"), "barangay_hall")

func test_play_event_effect_via_event_bus_fires_the_event() -> void:
	_state.set_quest_state("web_act1_clearance", "done")
	get_node("/root/EffectRunner").run_one({"play_event": "barangay_meeting"})
	assert_true(_state.events_fired.has("barangay_meeting"))
	assert_true(_dialogue.is_open)

func test_play_event_warns_on_unknown_event_and_does_not_crash() -> void:
	get_node("/root/EventRunner").play_event("no_such_event")
	assert_false(_state.events_fired.has("no_such_event"))
