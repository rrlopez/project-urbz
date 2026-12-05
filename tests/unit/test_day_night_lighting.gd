extends GutTest

var _lighting: DayNightLighting
var _light: DirectionalLight3D

func before_each() -> void:
	_light = DirectionalLight3D.new()
	add_child_autofree(_light)
	_lighting = DayNightLighting.new()
	add_child_autofree(_lighting)
	_lighting.light_path = _lighting.get_path_to(_light)
	_lighting.tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	_lighting._ready()

func _shine_dir() -> Vector3:
	return -_light.global_transform.basis.z

func test_light_shines_down_at_noon() -> void:
	_lighting.apply_time(720.0)
	assert_lt(_shine_dir().y, -0.8)

## Regression: the old pitch mapping shone up from under the ground from noon to sunset.
func test_light_shines_down_in_the_afternoon() -> void:
	_lighting.apply_time(900.0)
	assert_lt(_shine_dir().y, -0.3)

func test_moonlight_shines_down_at_midnight() -> void:
	_lighting.apply_time(0.0)
	assert_lt(_shine_dir().y, -0.5)
	assert_eq(_light.light_color, _lighting.tuning.night_color)

func test_noon_is_full_energy_midnight_is_moonlit() -> void:
	_lighting.apply_time(720.0)
	assert_almost_eq(_light.light_energy, _lighting.tuning.day_energy, 0.001)
	_lighting.apply_time(0.0)
	assert_almost_eq(_light.light_energy, _lighting.tuning.night_energy, 0.001)

func test_yaw_sweeps_east_to_west_across_the_day() -> void:
	_lighting.apply_time(_lighting.tuning.sunrise_minute)
	assert_almost_eq(_light.rotation_degrees.y, _lighting.tuning.sun_yaw_rise_deg, 0.01)
	_lighting.apply_time(_lighting.tuning.sunset_minute)
	assert_almost_eq(_light.rotation_degrees.y, _lighting.tuning.sun_yaw_set_deg, 0.01)
