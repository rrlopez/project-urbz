extends GutTest
## End-to-end Step 17 demo: hear the rumor (bark/dialogue trigger) -> believe
## it -> Manong Ben appears at the tricycle terminal -> complete his favor
## quest (longcut route, no requirement) -> jeepney_fast_travel unlocks ->
## fast travel works (step-17 plan Tests).

const BEN_ID: String = "jeepney_barker_manong_ben"

var _state: Node
var _event_bus: Node
var _clock: Node
var _runner: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_event_bus = get_node("/root/EventBus")
	_clock = get_node("/root/GameClock")
	_runner = get_node("/root/QuestRunner")
	_state.reset()
	_clock.total_minutes = 0
	_runner.recheck_all()

func after_each() -> void:
	var dialogue_runner: Node = get_node("/root/DialogueRunner")
	if bool(dialogue_runner.get("is_open")):
		dialogue_runner.end()
	_state.reset()

func test_full_flow_hear_rumor_discover_ben_do_favor_unlock_travel() -> void:
	# Ben starts hidden.
	assert_eq(_state.get_npc_state(BEN_ID), "hidden")

	# Hear the rumor (the dialogue choice's effect, reused bark/dialogue
	# infrastructure) and let it spread to belief over a few hours.
	get_node("/root/EffectRunner").run_one({"start_rumor": "rumor_barker_knows_all_routes"})
	_event_bus.hour_changed.emit(1)
	_event_bus.hour_changed.emit(2)
	_event_bus.hour_changed.emit(3)
	assert_true(_state.has_flag("heard_barker_rumor"))

	# Player walks into the tricycle terminal: Ben reveals himself.
	_event_bus.location_entered.emit("tricycle_terminal")
	assert_eq(_state.get_npc_state(BEN_ID), "active")
	assert_true(_state.has_flag("met_manong_ben"))

	# Do the favor via the no-requirement longcut route (ask Lola, wait a day).
	_event_bus.npc_talk_requested.emit("lola_pacing")
	assert_eq(_state.get_quest_state("barker_purse_longcut_poso"), "active")
	_clock.jump_days(1)
	assert_eq(_state.get_quest_state("barker_purse_longcut_poso"), "done")
	assert_eq(_state.get_quest_state("barker_lost_coin_purse"), "done")

	# Completing the web runs Ben's unlock_on_favor.reward exactly once.
	assert_true(_state.is_service_unlocked("jeepney_fast_travel"))

	# Fast travel now works between the service's stops.
	watch_signals(_event_bus)
	get_node("/root/FastTravel").travel("sari_sari_store")
	assert_signal_emitted_with_parameters(_event_bus, "fast_travel_requested", ["sari_sari_store"])

func test_location_entered_elsewhere_does_not_reveal_ben() -> void:
	get_node("/root/EffectRunner").run_one({"start_rumor": "rumor_barker_knows_all_routes"})
	_event_bus.hour_changed.emit(1)
	_event_bus.hour_changed.emit(2)
	_event_bus.hour_changed.emit(3)
	_event_bus.location_entered.emit("poso")
	assert_eq(_state.get_npc_state(BEN_ID), "hidden")

func test_ben_stays_hidden_until_rumor_is_believed() -> void:
	_event_bus.location_entered.emit("tricycle_terminal")
	assert_eq(_state.get_npc_state(BEN_ID), "hidden")
