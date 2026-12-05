extends GutTest

var _tuning: ClockTuning

func before_each() -> void:
	_tuning = load("res://resources/clock_tuning.tres") as ClockTuning

func test_sun_path_fields_load() -> void:
	assert_almost_eq(_tuning.sun_max_elevation_deg, 62.0, 0.001)
	assert_almost_eq(_tuning.moon_max_elevation_deg, 50.0, 0.001)
	assert_almost_eq(_tuning.sun_yaw_rise_deg, -45.0, 0.001)
	assert_almost_eq(_tuning.sun_yaw_set_deg, 105.0, 0.001)
	assert_gt(_tuning.horizon_fade_deg, 0.0)
	assert_gt(_tuning.golden_hour_elevation_deg, 0.0)
	assert_gt(_tuning.twilight_depth_deg, 0.0)
	assert_gt(_tuning.day_sky_elevation_deg, 0.0)

func test_sky_and_ambient_fields_load() -> void:
	assert_eq(_tuning.day_sky_color, Color(0.5294, 0.7294, 0.8588))
	assert_eq(_tuning.night_ambient_color, Color(0.45, 0.55, 0.85))
	assert_almost_eq(_tuning.day_ambient_energy, 0.5, 0.001)

## Guard against the playtest complaint "night is so dark": night ambient must stay readable.
func test_night_is_not_pitch_black() -> void:
	var c: Color = _tuning.night_ambient_color
	var luminance: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	assert_gt(luminance * _tuning.night_ambient_energy, 0.07)
	assert_gt(_tuning.night_energy, 0.1)
