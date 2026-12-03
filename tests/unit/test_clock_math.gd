extends GutTest

var _tuning: ClockTuning

func before_each() -> void:
	_tuning = load("res://resources/clock_tuning.tres") as ClockTuning

func test_format_hhmm_pads_single_digits() -> void:
	assert_eq(ClockMath.format_hhmm(65), "01:05")

func test_format_hhmm_midnight() -> void:
	assert_eq(ClockMath.format_hhmm(0), "00:00")

func test_format_hhmm_wraps_above_1440() -> void:
	assert_eq(ClockMath.format_hhmm(1440 + 65), "01:05")

func test_date_from_day_one_is_start_date() -> void:
	var date: Dictionary = ClockMath.date_from_day(1, 1, 1)
	assert_eq(date.month, 1)
	assert_eq(date.day, 1)

func test_date_from_day_rolls_over_month() -> void:
	var date: Dictionary = ClockMath.date_from_day(32, 1, 1)
	assert_eq(date.month, 2)
	assert_eq(date.day, 1)

func test_date_from_day_wraps_after_365() -> void:
	var date: Dictionary = ClockMath.date_from_day(366, 1, 1)
	assert_eq(date.month, 1)
	assert_eq(date.day, 1)

func test_weekday_day_one_is_start_weekday() -> void:
	assert_eq(ClockMath.weekday(1, 0), 0)

func test_weekday_wraps_after_seven_days() -> void:
	assert_eq(ClockMath.weekday(8, 0), 0)
	assert_eq(ClockMath.weekday(2, 0), 1)

func test_is_payday_on_15th() -> void:
	assert_true(ClockMath.is_payday(1, 15))

func test_is_payday_on_last_day_of_month() -> void:
	assert_true(ClockMath.is_payday(2, 28))
	assert_true(ClockMath.is_payday(4, 30))

func test_is_payday_false_otherwise() -> void:
	assert_false(ClockMath.is_payday(1, 14))

func test_day_type_forced_overrides_everything() -> void:
	assert_eq(ClockMath.day_type(1, "payday", _tuning), "payday")

func test_day_type_payday_overrides_weekend() -> void:
	# day_index 105 = Apr 15 (the 15th, payday) and also a Sunday (weekend) with this
	# calendar start; payday must win per D4.
	var date: Dictionary = ClockMath.date_from_day(105, _tuning.start_month, _tuning.start_day)
	assert_eq(date.month, 4)
	assert_eq(date.day, 15)
	assert_eq(ClockMath.weekday(105, _tuning.start_weekday), 6)
	assert_eq(ClockMath.day_type(105, "", _tuning), "payday")

func test_day_type_weekend_saturday() -> void:
	# day_index 6 = Jan 6, weekday (0+6-1)%7 = 5 = Saturday.
	assert_eq(ClockMath.day_type(6, "", _tuning), "weekend")

func test_day_type_plain_weekday() -> void:
	# day_index 2 = Jan 2, weekday (0+2-1)%7 = 1 = Tuesday.
	assert_eq(ClockMath.day_type(2, "", _tuning), "weekday")

func test_season_boundaries() -> void:
	assert_eq(ClockMath.season(1, 1), "season.dry")
	assert_eq(ClockMath.season(3, 31), "season.dry")
	assert_eq(ClockMath.season(4, 1), "season.fiesta")
	assert_eq(ClockMath.season(5, 31), "season.fiesta")
	assert_eq(ClockMath.season(6, 1), "season.rainy")
	assert_eq(ClockMath.season(9, 30), "season.rainy")
	assert_eq(ClockMath.season(10, 1), "season.election")
	assert_eq(ClockMath.season(11, 30), "season.election")
	assert_eq(ClockMath.season(12, 1), "season.late_year")
	assert_eq(ClockMath.season(12, 31), "season.late_year")

func test_is_rainy_covers_june_through_october() -> void:
	assert_true(ClockMath.is_rainy(6))
	assert_true(ClockMath.is_rainy(10))
	assert_false(ClockMath.is_rainy(11))
	assert_false(ClockMath.is_rainy(5))

func test_next_speed_clamps_at_max() -> void:
	assert_eq(ClockMath.next_speed(3, 3), 3)
	assert_eq(ClockMath.next_speed(1, 3), 2)

func test_prev_speed_clamps_at_min() -> void:
	assert_eq(ClockMath.prev_speed(1, 1), 1)
	assert_eq(ClockMath.prev_speed(2, 1), 1)

func test_sun_angle_sunrise_is_minus_90() -> void:
	assert_almost_eq(ClockMath.sun_angle(360, 360, 1080), -90.0, 0.01)

func test_sun_angle_overhead_is_zero() -> void:
	assert_almost_eq(ClockMath.sun_angle(720, 360, 1080), 0.0, 0.01)

func test_sun_angle_sunset_is_90() -> void:
	assert_almost_eq(ClockMath.sun_angle(1080, 360, 1080), 90.0, 0.01)

func test_sun_angle_midnight_differs_from_noon() -> void:
	var noon: float = ClockMath.sun_angle(720, 360, 1080)
	var midnight: float = ClockMath.sun_angle(0, 360, 1080)
	assert_ne(noon, midnight)

func test_sun_color_is_night_at_midnight() -> void:
	assert_eq(ClockMath.sun_color(0, _tuning), _tuning.night_color)

func test_sun_color_is_day_at_noon() -> void:
	assert_eq(ClockMath.sun_color(720, _tuning), _tuning.day_color)

func test_sun_energy_is_dim_at_midnight() -> void:
	assert_almost_eq(ClockMath.sun_energy(0, _tuning), _tuning.night_energy, 0.001)

func test_sun_energy_is_full_at_noon() -> void:
	assert_almost_eq(ClockMath.sun_energy(720, _tuning), _tuning.day_energy, 0.001)
