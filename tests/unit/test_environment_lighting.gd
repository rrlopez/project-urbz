extends GutTest

var _lighting: EnvironmentLighting
var _world_environment: WorldEnvironment
var _environment: Environment

func before_each() -> void:
	_environment = Environment.new()
	_world_environment = WorldEnvironment.new()
	_world_environment.environment = _environment
	add_child_autofree(_world_environment)
	_lighting = EnvironmentLighting.new()
	add_child_autofree(_lighting)
	_lighting.environment_path = _lighting.get_path_to(_world_environment)
	_lighting.tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	_lighting._ready()

func test_midnight_matches_clock_math_night_keyframes() -> void:
	_lighting.apply_time(0)
	assert_eq(_environment.background_color, ClockMath.sky_color(0, _lighting.tuning))
	assert_eq(_environment.ambient_light_color, ClockMath.ambient_color(0, _lighting.tuning))
	assert_almost_eq(_environment.ambient_light_energy, ClockMath.ambient_energy(0, _lighting.tuning), 0.001)

func test_dawn_matches_clock_math() -> void:
	var minute_of_day: int = 360
	_lighting.apply_time(minute_of_day)
	assert_eq(_environment.background_color, ClockMath.sky_color(minute_of_day, _lighting.tuning))
	assert_eq(_environment.ambient_light_color, ClockMath.ambient_color(minute_of_day, _lighting.tuning))
	assert_almost_eq(_environment.ambient_light_energy, ClockMath.ambient_energy(minute_of_day, _lighting.tuning), 0.001)

func test_noon_matches_clock_math_day_keyframes() -> void:
	_lighting.apply_time(720)
	assert_eq(_environment.background_color, ClockMath.sky_color(720, _lighting.tuning))
	assert_eq(_environment.ambient_light_color, ClockMath.ambient_color(720, _lighting.tuning))
	assert_almost_eq(_environment.ambient_light_energy, ClockMath.ambient_energy(720, _lighting.tuning), 0.001)

func test_dusk_matches_clock_math() -> void:
	var minute_of_day: int = 1080
	_lighting.apply_time(minute_of_day)
	assert_eq(_environment.background_color, ClockMath.sky_color(minute_of_day, _lighting.tuning))
	assert_eq(_environment.ambient_light_color, ClockMath.ambient_color(minute_of_day, _lighting.tuning))
	assert_almost_eq(_environment.ambient_light_energy, ClockMath.ambient_energy(minute_of_day, _lighting.tuning), 0.001)

func test_null_environment_path_is_safe_no_op() -> void:
	var lone: EnvironmentLighting = EnvironmentLighting.new()
	add_child_autofree(lone)
	lone.tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	lone._ready()
	lone.apply_time(720)
	assert_null(lone._world_environment)
