class_name FollowCamera
extends Camera3D
## Orthographic camera that smoothly follows a target node and zooms within limits.
## Scene-local only: wired via exported NodePath, no EventBus/GameState coupling.

@export var target_path: NodePath
@export var pitch_deg: float = 45.0
@export var yaw_deg: float = 45.0
@export var distance: float = 15.0
@export var follow_speed: float = 6.0
@export var zoom_min: float = 8.0
@export var zoom_max: float = 24.0
@export var zoom_step: float = 2.0
@export var zoom_speed: float = 6.0

var _target: Node3D
var _offset: Vector3
var _target_size: float

func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	_target_size = size
	_offset = compute_offset()
	rotation_degrees = Vector3(-pitch_deg, yaw_deg, 0.0)
	if not target_path.is_empty():
		_target = get_node(target_path) as Node3D
	if _target != null:
		global_position = _target.global_position + _offset

func _process(delta: float) -> void:
	if _target == null:
		return
	var follow_factor: float = 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(_target.global_position + _offset, follow_factor)
	var zoom_factor: float = 1.0 - exp(-zoom_speed * delta)
	size = lerpf(size, _target_size, zoom_factor)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		_target_size = clamp_zoom(_target_size - zoom_step)
	elif event.is_action_pressed("zoom_out"):
		_target_size = clamp_zoom(_target_size + zoom_step)

## Returns the fixed camera offset from the target, derived from pitch/yaw/distance.
func compute_offset() -> Vector3:
	var pitch_rad: float = deg_to_rad(pitch_deg)
	var yaw_rad: float = deg_to_rad(yaw_deg)
	var horizontal: float = distance * cos(pitch_rad)
	var height: float = distance * sin(pitch_rad)
	var x: float = horizontal * sin(yaw_rad)
	var z: float = horizontal * cos(yaw_rad)
	return Vector3(x, height, z)

## Clamps a requested ortho size to the configured zoom bounds.
func clamp_zoom(value: float) -> float:
	return clampf(value, zoom_min, zoom_max)
