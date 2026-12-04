extends GutTest
## DialogueRunner integration: starting/advancing/ending both demo dialogues
## (Lola Pacing, Jun-Jun) end to end against the real DataRegistry content,
## plus Decision 3 (cancel/end works from any node, not just end: true).

var _runner: Node
var _event_bus: Node

func before_each() -> void:
	_runner = get_node("/root/DialogueRunner")
	_event_bus = get_node("/root/EventBus")
	get_node("/root/GameState").reset()
	get_node("/root/DataRegistry").load_all()

func after_each() -> void:
	if bool(_runner.get("is_open")):
		_runner.end()

func test_start_lola_pacing_intro_shows_first_variant() -> void:
	watch_signals(_event_bus)
	_runner.start("lola_pacing_intro")
	assert_true(_runner.is_open)
	assert_signal_emitted(_event_bus, "dialogue_started")
	assert_signal_emitted(_event_bus, "dialogue_line_shown")

func test_lola_pacing_intro_reaches_menu_and_ends_on_leave_choice() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue() # advance from the no-choices "greeting" node to "menu"
	assert_true(_runner.is_open)
	_runner.choose(2) # pc.leave, end: true
	assert_false(_runner.is_open)

func test_jun_jun_pacheco_intro_reaches_menu_and_ends_on_leave_choice() -> void:
	_runner.start("jun_jun_pacheco_intro")
	_runner.continue_dialogue()
	_runner.choose(2) # pc.leave, end: true
	assert_false(_runner.is_open)

func test_set_flag_choice_sets_met_flag_and_ends() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help -> set_flag met_lola_pacing, end: true
	assert_true(get_node("/root/GameState").has_flag("met_lola_pacing"))
	assert_false(_runner.is_open)

func test_relationship_delta_choice_applies_live_without_crashing() -> void:
	get_node("/root/GameState").reset()
	watch_signals(_event_bus)
	_runner.start("jun_jun_pacheco_intro")
	_runner.continue_dialogue()
	_runner.choose(1) # pc.offer_tip -> relationship_delta (live), end: true
	assert_signal_emitted(_event_bus, "relationship_changed")
	assert_eq(get_node("/root/GameState").get_relationship("jun_jun_pacheco"), 5)
	assert_false(_runner.is_open)
	get_node("/root/GameState").reset()

func test_greeting_variant_changes_once_met_flag_is_set() -> void:
	get_node("/root/GameState").set_flag("met_lola_pacing")
	watch_signals(_event_bus)
	_runner.start("lola_pacing_intro")
	assert_signal_emit_count(_event_bus, "dialogue_line_shown", 1)
	var params: Array = get_signal_parameters(_event_bus, "dialogue_line_shown", 0)
	var texts: Dictionary = get_node("/root/DataRegistry").get_entry("text", "en")
	assert_eq(params[1], texts["lola.greet.default"], "already-met default variant should show, not the first-time greeting")

func test_end_works_from_a_non_end_node_decision_3() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue() # now at "menu", which has choices (not an end: true node itself)
	assert_true(_runner.is_open)
	_runner.end()
	assert_false(_runner.is_open)

func test_node_speaker_override_shows_narrator_not_dialogue_speaker() -> void:
	watch_signals(_event_bus)
	_runner.start("intro_arrival") # top-level speaker is lola_pacing; "arrival" node overrides to narrator
	var params: Array = get_signal_parameters(_event_bus, "dialogue_line_shown", 0)
	assert_eq(params[0], "narrator")

func test_node_without_speaker_override_falls_back_to_dialogue_speaker() -> void:
	watch_signals(_event_bus)
	_runner.start("intro_arrival")
	_runner.continue_dialogue() # "arrival" (narrator) -> "lola_greets" (no override)
	var params: Array = get_signal_parameters(_event_bus, "dialogue_line_shown", 1)
	assert_eq(params[0], "lola_pacing")

func test_starting_an_unknown_dialogue_does_not_open() -> void:
	_runner.start("nonexistent_intro")
	assert_push_error("[DialogueRunner] unknown dialogue 'nonexistent_intro'")
	assert_false(_runner.is_open)
