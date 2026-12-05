extends GutTest

var _clock: GameClockAutoload

func before_each() -> void:
	_clock = GameClockAutoload.new()
	_clock.tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	add_child_autofree(_clock)

func test_ready_starts_at_start_hour() -> void:
	assert_eq(_clock.total_minutes, _clock.tuning.start_hour * 60)

func test_process_advances_at_1x() -> void:
	var start: int = _clock.total_minutes
	_clock._process(1.0)
	assert_eq(_clock.total_minutes, start + 1)

func test_process_advances_at_4x_when_speed_increased() -> void:
	_clock.increase_speed()
	_clock.increase_speed()
	var start: int = _clock.total_minutes
	_clock._process(1.0)
	assert_eq(_clock.total_minutes, start + 4)

func test_process_does_not_advance_when_paused() -> void:
	_clock.toggle_pause()
	var start: int = _clock.total_minutes
	_clock._process(5.0)
	assert_eq(_clock.total_minutes, start)

func test_toggle_pause_does_not_change_speed_index() -> void:
	_clock.increase_speed()
	var speed_before: int = _clock.speed_index
	_clock.toggle_pause()
	assert_eq(_clock.speed_index, speed_before)
	assert_true(_clock.paused)

func test_decrease_speed_clamps_at_1x() -> void:
	_clock.decrease_speed()
	_clock.decrease_speed()
	assert_eq(_clock.speed_index, 1)

func test_increase_speed_clamps_at_fastest() -> void:
	_clock.increase_speed()
	_clock.increase_speed()
	_clock.increase_speed()
	assert_eq(_clock.speed_index, _clock.tuning.speed_presets.size() - 1)

func test_jump_hours_emits_minute_changed_each_minute() -> void:
	watch_signals(get_node("/root/EventBus"))
	_clock.jump_hours(1)
	assert_signal_emit_count(get_node("/root/EventBus"), "minute_changed", 60)

func test_jump_hours_emits_hour_changed_once() -> void:
	watch_signals(get_node("/root/EventBus"))
	_clock.jump_hours(1)
	assert_signal_emit_count(get_node("/root/EventBus"), "hour_changed", 1)

func test_jump_days_emits_only_final_minute_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_clock.jump_days(1)
	assert_signal_emit_count(get_node("/root/EventBus"), "minute_changed", 1)

func test_jump_days_emits_24_hour_changed_and_1_day_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_clock.jump_days(1)
	assert_signal_emit_count(get_node("/root/EventBus"), "hour_changed", 24)
	assert_signal_emit_count(get_node("/root/EventBus"), "day_changed", 1)

func test_jump_days_advances_total_minutes_by_1440() -> void:
	var start: int = _clock.total_minutes
	_clock.jump_days(1)
	assert_eq(_clock.total_minutes, start + 1440)

func test_force_day_type_emits_day_type_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_clock.force_day_type("payday")
	assert_signal_emit_count(get_node("/root/EventBus"), "day_type_changed", 1)
	assert_eq(_clock.get_day_type(), "payday")

func test_force_day_type_no_signal_when_unchanged() -> void:
	_clock.force_day_type("weekday")
	watch_signals(get_node("/root/EventBus"))
	_clock.force_day_type("weekday")
	assert_signal_emit_count(get_node("/root/EventBus"), "day_type_changed", 0)

func test_forced_day_type_clears_at_midnight() -> void:
	_clock.force_day_type("payday")
	_clock.jump_days(1)
	assert_eq(_clock.forced_day_type, "")

func test_total_minutes_float_includes_fraction() -> void:
	var start: int = _clock.total_minutes
	_clock._process(0.5)
	assert_almost_eq(_clock.get_total_minutes_float(), float(start) + 0.5, 0.0001)
