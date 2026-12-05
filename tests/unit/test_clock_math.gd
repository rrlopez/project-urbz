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

func _midday() -> float:
	return (_tuning.sunrise_minute + _tuning.sunset_minute) / 2.0

func _assert_color_near(actual: Color, expected: Color, msg: String = "") -> void:
	assert_almost_eq(actual.r, expected.r, 0.002, msg)
	assert_almost_eq(actual.g, expected.g, 0.002, msg)
	assert_almost_eq(actual.b, expected.b, 0.002, msg)

func test_sun_elevation_is_zero_at_sunrise_and_sunset() -> void:
	assert_almost_eq(ClockMath.sun_elevation(_tuning.sunrise_minute, _tuning), 0.0, 0.01)
	assert_almost_eq(ClockMath.sun_elevation(_tuning.sunset_minute, _tuning), 0.0, 0.01)

func test_sun_elevation_peaks_at_midday() -> void:
	assert_almost_eq(ClockMath.sun_elevation(_midday(), _tuning), _tuning.sun_max_elevation_deg, 0.01)

func test_sun_is_below_horizon_at_midnight() -> void:
	assert_lt(ClockMath.sun_elevation(0, _tuning), 0.0)

## Regression: Step 4's pitch was 90 deg out of phase (straight down at sunrise, horizontal at
## noon, shining up from under the ground all afternoon).
func test_light_never_shines_upward() -> void:
	for m in range(0, 1440, 10):
		assert_true(ClockMath.light_rotation_degrees(m, _tuning).x <= 0.0001, "light shines upward at minute %d" % m)

func test_light_is_high_at_noon_and_horizontal_at_sunrise() -> void:
	assert_almost_eq(ClockMath.light_rotation_degrees(_midday(), _tuning).x, -_tuning.sun_max_elevation_deg, 0.01)
	assert_almost_eq(ClockMath.light_rotation_degrees(_tuning.sunrise_minute, _tuning).x, 0.0, 0.01)

func test_light_follows_moon_at_midnight() -> void:
	assert_almost_eq(ClockMath.light_rotation_degrees(0, _tuning).x, -_tuning.moon_max_elevation_deg, 0.01)

func test_light_yaw_sweeps_rise_to_set() -> void:
	assert_almost_eq(ClockMath.light_rotation_degrees(_tuning.sunrise_minute, _tuning).y, _tuning.sun_yaw_rise_deg, 0.01)
	assert_almost_eq(ClockMath.light_rotation_degrees(_tuning.sunset_minute, _tuning).y, _tuning.sun_yaw_set_deg, 0.01)
	assert_almost_eq(ClockMath.light_rotation_degrees(_midday(), _tuning).y, (_tuning.sun_yaw_rise_deg + _tuning.sun_yaw_set_deg) / 2.0, 0.01)

func test_fractional_minutes_move_the_sun_smoothly() -> void:
	var a: float = ClockMath.sun_elevation(600.0, _tuning)
	var b: float = ClockMath.sun_elevation(600.5, _tuning)
	var c: float = ClockMath.sun_elevation(601.0, _tuning)
	assert_true(a < b and b < c)

func test_light_color_day_moon_and_warm() -> void:
	_assert_color_near(ClockMath.light_color(_midday(), _tuning), _tuning.day_color)
	assert_eq(ClockMath.light_color(0, _tuning), _tuning.night_color)
	_assert_color_near(ClockMath.light_color(_tuning.sunrise_minute, _tuning), _tuning.dawn_dusk_color)

func test_light_energy_full_at_noon_moonlit_at_midnight() -> void:
	assert_almost_eq(ClockMath.light_energy(_midday(), _tuning), _tuning.day_energy, 0.001)
	assert_almost_eq(ClockMath.light_energy(0, _tuning), _tuning.night_energy, 0.001)

func test_light_energy_is_near_zero_at_the_sun_moon_handoff() -> void:
	for m in [_tuning.sunrise_minute, _tuning.sunset_minute]:
		assert_almost_eq(ClockMath.light_energy(m, _tuning), 0.0, 0.001)
	assert_lt(ClockMath.light_energy(_tuning.sunset_minute - 1, _tuning), 0.05)
	assert_lt(ClockMath.light_energy(_tuning.sunset_minute + 1, _tuning), 0.05)

func test_sky_color_endpoints() -> void:
	_assert_color_near(ClockMath.sky_color(_midday(), _tuning), _tuning.day_sky_color)
	_assert_color_near(ClockMath.sky_color(0, _tuning), _tuning.night_sky_color)
	_assert_color_near(ClockMath.sky_color(_tuning.sunrise_minute, _tuning), _tuning.dawn_dusk_sky_color)
	_assert_color_near(ClockMath.sky_color(_tuning.sunset_minute, _tuning), _tuning.dawn_dusk_sky_color)

func test_ambient_endpoints() -> void:
	_assert_color_near(ClockMath.ambient_color(_midday(), _tuning), _tuning.day_ambient_color)
	_assert_color_near(ClockMath.ambient_color(0, _tuning), _tuning.night_ambient_color)
	assert_almost_eq(ClockMath.ambient_energy(_midday(), _tuning), _tuning.day_ambient_energy, 0.001)
	assert_almost_eq(ClockMath.ambient_energy(0, _tuning), _tuning.night_ambient_energy, 0.001)
