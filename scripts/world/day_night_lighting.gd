class_name DayNightLighting
extends Node
## Points at an existing DirectionalLight3D (and optional WorldEnvironment) in a district
## scene and updates its rotation/color/energy on EventBus.minute_changed using
## ClockMath's sun functions. Lighting only; does not create or own the light.

@export var light_path: NodePath
@export var tuning: ClockTuning

var _light: DirectionalLight3D

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	if not light_path.is_empty():
		_light = get_node(light_path) as DirectionalLight3D
	var event_bus: Node = get_node("/root/EventBus")
	if not event_bus.minute_changed.is_connected(_on_minute_changed):
		event_bus.minute_changed.connect(_on_minute_changed)
	var game_clock: Node = get_node("/root/GameClock")
	_on_minute_changed(game_clock.total_minutes)

## Handler for EventBus.minute_changed; updates the light's angle, color and energy.
func _on_minute_changed(total_minutes: int) -> void:
	if _light == null:
		return
	var minute_of_day: int = total_minutes % 1440
	var rot_deg: Vector3 = _light.rotation_degrees
	rot_deg.x = ClockMath.sun_angle(minute_of_day, tuning.sunrise_minute, tuning.sunset_minute)
	_light.rotation_degrees = rot_deg
	_light.light_color = ClockMath.sun_color(minute_of_day, tuning)
	_light.light_energy = ClockMath.sun_energy(minute_of_day, tuning)
