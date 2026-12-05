class_name DayNightLighting
extends Node
## Points at an existing DirectionalLight3D in a district scene and, every frame, sets its
## rotation/color/energy from ClockMath's sun/moon model using GameClock's fractional time,
## so the light moves smoothly between whole minutes. By day the light is the sun arcing
## east-to-west; by night it is the moon. Lighting only; does not create or own the light.
## Sibling to EnvironmentLighting, which does the same for the scene's WorldEnvironment.

@export var light_path: NodePath
@export var tuning: ClockTuning

var _light: DirectionalLight3D
var _game_clock: Node

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	if not light_path.is_empty():
		_light = get_node(light_path) as DirectionalLight3D
	_game_clock = get_node("/root/GameClock")
	apply_time(_game_clock.get_total_minutes_float())

func _process(_delta: float) -> void:
	apply_time(_game_clock.get_total_minutes_float())

## Sets the light's rotation, color and energy for total game minutes (fractional allowed).
func apply_time(total_minutes: float) -> void:
	if _light == null:
		return
	_light.rotation_degrees = ClockMath.light_rotation_degrees(total_minutes, tuning)
	_light.light_color = ClockMath.light_color(total_minutes, tuning)
	_light.light_energy = ClockMath.light_energy(total_minutes, tuning)
