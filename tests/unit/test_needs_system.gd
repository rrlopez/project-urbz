extends GutTest

var _needs: NeedsAutoload

func before_each() -> void:
	_needs = NeedsAutoload.new()
	add_child_autofree(_needs)

func test_ready_loads_six_needs_with_start_values() -> void:
	assert_eq(_needs.need_ids().size(), 6)
	assert_eq(_needs.get_value("hunger"), 70.0)
	assert_eq(_needs.get_value("energy"), 80.0)
	assert_eq(_needs.get_value("hygiene"), 75.0)
	assert_eq(_needs.get_value("fun"), 60.0)
	assert_eq(_needs.get_value("social"), 60.0)
	assert_eq(_needs.get_value("peace"), 70.0)

func test_hour_changed_decays_each_need_by_its_rate() -> void:
	_needs._on_hour_changed(8)
	assert_eq(_needs.get_value("hunger"), 66.0)
	assert_eq(_needs.get_value("energy"), 77.0)
	assert_eq(_needs.get_value("peace"), 69.0)

func test_need_delta_requested_refills_correct_need() -> void:
	_needs._on_need_delta_requested("hunger", 30.0)
	assert_eq(_needs.get_value("hunger"), 100.0)
	assert_eq(_needs.get_value("energy"), 80.0)

func test_need_changed_emitted_on_hour_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_needs._on_hour_changed(8)
	assert_signal_emitted(get_node("/root/EventBus"), "need_changed")

func test_need_critical_changed_emitted_once_on_crossing() -> void:
	# energy starts 80, critical 10; drop it to just above critical, then cross it.
	_needs._on_need_delta_requested("energy", -69.0)
	watch_signals(get_node("/root/EventBus"))
	_needs._on_need_delta_requested("energy", -1.0)
	assert_signal_emit_count(get_node("/root/EventBus"), "need_critical_changed", 1)
	assert_true(_needs.is_critical("energy"))

func test_need_critical_changed_emitted_again_on_recovery() -> void:
	_needs._on_need_delta_requested("energy", -71.0)
	assert_true(_needs.is_critical("energy"))
	watch_signals(get_node("/root/EventBus"))
	_needs._on_need_delta_requested("energy", 50.0)
	assert_signal_emit_count(get_node("/root/EventBus"), "need_critical_changed", 1)
	assert_false(_needs.is_critical("energy"))
