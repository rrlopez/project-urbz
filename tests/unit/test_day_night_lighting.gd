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

func test_noon_and_midnight_angles_differ() -> void:
	_lighting._on_minute_changed(720)
	var noon_angle: float = _light.rotation_degrees.x
	_lighting._on_minute_changed(0)
	var midnight_angle: float = _light.rotation_degrees.x
	assert_ne(noon_angle, midnight_angle)

func test_noon_and_midnight_colors_differ() -> void:
	_lighting._on_minute_changed(720)
	var noon_color: Color = _light.light_color
	_lighting._on_minute_changed(0)
	var midnight_color: Color = _light.light_color
	assert_ne(noon_color, midnight_color)

func test_noon_is_full_energy_midnight_is_dim() -> void:
	_lighting._on_minute_changed(720)
	assert_almost_eq(_light.light_energy, _lighting.tuning.day_energy, 0.001)
	_lighting._on_minute_changed(0)
	assert_almost_eq(_light.light_energy, _lighting.tuning.night_energy, 0.001)
