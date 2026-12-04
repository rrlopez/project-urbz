extends GutTest
## RumorSystemAutoload: start/tick/believe-once/correction-stops-spread
## (step-17 plan task 3).

var _state: Node
var _system: Node
var _event_bus: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_system = get_node("/root/RumorSystem")
	_event_bus = get_node("/root/EventBus")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_start_rumor_warns_and_noops_for_unknown_rumor() -> void:
	_system.start_rumor("rumor_does_not_exist")
	assert_true(_state.get_rumor_entry("rumor_does_not_exist").is_empty())

func test_start_rumor_adds_entry_with_zero_reach() -> void:
	_system.start_rumor("rumor_barker_knows_all_routes")
	var entry: Dictionary = _state.get_rumor_entry("rumor_barker_knows_all_routes")
	assert_eq(entry.reach, 0.0)
	assert_false(entry.believed)

func test_hour_changed_ticks_reach_up_and_believes_once_full() -> void:
	# spread_rate 0.4, channels {gossip: 1.0} -> +0.4 reach per hour.
	_system.start_rumor("rumor_barker_knows_all_routes")
	_event_bus.hour_changed.emit(1)
	assert_almost_eq(_state.get_rumor_entry("rumor_barker_knows_all_routes").reach, 0.4, 0.001)
	assert_false(bool(_state.get_rumor_entry("rumor_barker_knows_all_routes").believed))
	_event_bus.hour_changed.emit(2)
	_event_bus.hour_changed.emit(3)
	assert_true(bool(_state.get_rumor_entry("rumor_barker_knows_all_routes").believed))
	assert_true(_state.has_flag("heard_barker_rumor"))

func test_believe_runs_effects_when_believed_exactly_once() -> void:
	watch_signals(_event_bus)
	_system.start_rumor("rumor_barker_knows_all_routes")
	_system.believe("rumor_barker_knows_all_routes")
	_system.believe("rumor_barker_knows_all_routes")
	assert_signal_emit_count(_event_bus, "rumor_believed", 1)

func test_correct_with_unknown_correction_id_does_not_stop_rumor() -> void:
	_system.start_rumor("rumor_barker_knows_all_routes")
	_system.correct("rumor_barker_knows_all_routes", "not_a_real_correction")
	assert_false(bool(_state.get_rumor_entry("rumor_barker_knows_all_routes").corrected))

func test_correct_with_listed_correction_stops_further_spread_and_belief() -> void:
	_system.start_rumor("rumor_barker_knows_all_routes")
	_system.correct("rumor_barker_knows_all_routes", "correction_ben_denies_barker_rumor")
	assert_true(bool(_state.get_rumor_entry("rumor_barker_knows_all_routes").corrected))
	_event_bus.hour_changed.emit(1)
	_event_bus.hour_changed.emit(2)
	_event_bus.hour_changed.emit(3)
	assert_eq(_state.get_rumor_entry("rumor_barker_knows_all_routes").reach, 0.0)
	assert_false(bool(_state.get_rumor_entry("rumor_barker_knows_all_routes").believed))
	assert_false(_state.has_flag("heard_barker_rumor"))
