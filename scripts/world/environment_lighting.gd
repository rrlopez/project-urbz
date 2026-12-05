class_name EnvironmentLighting
extends Node
## Points at an existing WorldEnvironment in a district scene and, every frame, sets its
## sky/ambient color and ambient energy from ClockMath (blended by sun elevation) using
## GameClock's fractional time. Lighting only; sibling to DayNightLighting (one
## responsibility per script), does not create or own the Environment resource.

@export var environment_path: NodePath
@export var tuning: ClockTuning

var _world_environment: WorldEnvironment
var _game_clock: Node

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	if not environment_path.is_empty():
		_world_environment = get_node(environment_path) as WorldEnvironment
	_game_clock = get_node("/root/GameClock")
	apply_time(_game_clock.get_total_minutes_float())

func _process(_delta: float) -> void:
	apply_time(_game_clock.get_total_minutes_float())

## Sets the Environment's background/ambient color and ambient energy for total game minutes.
func apply_time(total_minutes: float) -> void:
	if _world_environment == null or _world_environment.environment == null:
		return
	var environment: Environment = _world_environment.environment
	environment.background_color = ClockMath.sky_color(total_minutes, tuning)
	environment.ambient_light_color = ClockMath.ambient_color(total_minutes, tuning)
	environment.ambient_light_energy = ClockMath.ambient_energy(total_minutes, tuning)
