extends GutTest
## FastTravelAutoload: can_travel gating on unlocked_services/stops, travel
## emitting fast_travel_requested, and the "travel:<stop>" dialogue choice_id
## dispatch (step-17 plan task 8).

var _state: Node
var _travel: Node
var _event_bus: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_travel = get_node("/root/FastTravel")
	_event_bus = get_node("/root/EventBus")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_get_service_resolves_jeepney_fast_travel_from_manong_ben() -> void:
	var service: Dictionary = _travel.get_service("jeepney_fast_travel")
	assert_eq(service.get("id"), "jeepney_fast_travel")
	assert_true((service.get("stops") as Array).has("poso"))

func test_can_travel_false_when_service_not_unlocked() -> void:
	assert_false(_travel.can_travel("jeepney_fast_travel", "poso"))

func test_can_travel_false_for_a_stop_not_in_the_service() -> void:
	_state.unlock_service("jeepney_fast_travel")
	assert_false(_travel.can_travel("jeepney_fast_travel", "basketball_court"))

func test_can_travel_true_once_unlocked_for_a_listed_stop() -> void:
	_state.unlock_service("jeepney_fast_travel")
	assert_true(_travel.can_travel("jeepney_fast_travel", "sari_sari_store"))

func test_travel_emits_fast_travel_requested_when_allowed() -> void:
	watch_signals(_event_bus)
	_state.unlock_service("jeepney_fast_travel")
	_travel.travel("poso")
	assert_signal_emitted_with_parameters(_event_bus, "fast_travel_requested", ["poso"])

func test_travel_noops_when_not_unlocked() -> void:
	watch_signals(_event_bus)
	_travel.travel("poso")
	assert_signal_not_emitted(_event_bus, "fast_travel_requested")

func test_quest_choice_made_with_travel_prefix_dispatches_travel() -> void:
	watch_signals(_event_bus)
	_state.unlock_service("jeepney_fast_travel")
	_event_bus.quest_choice_made.emit("travel:sari_sari_store")
	assert_signal_emitted_with_parameters(_event_bus, "fast_travel_requested", ["sari_sari_store"])

func test_quest_choice_made_without_travel_prefix_is_ignored() -> void:
	watch_signals(_event_bus)
	_state.unlock_service("jeepney_fast_travel")
	_event_bus.quest_choice_made.emit("bullying_court:talk_it_out")
	assert_signal_not_emitted(_event_bus, "fast_travel_requested")
