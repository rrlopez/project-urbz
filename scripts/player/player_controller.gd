class_name PlayerController
extends CharacterBody3D
## Direct, camera-relative player movement (keyboard + controller). Gravity, soft
## wall/prop collision via move_and_slide, run as a hold modifier. Math delegated
## to MovementMath; tuning values loaded from a MovementTuning resource.

const ANALOG_DEADZONE: float = 0.2
const GRAVITY: float = 9.8

## Shared silhouette material (Step 21A occlusion): same ShaderMaterial
## resource used by NpcCharacter, applied as material_overlay on the
## player's mesh; OcclusionManager drives tint_color/alpha per-instance.
const SilhouetteMaterial: ShaderMaterial = preload("res://assets/materials/occlusion_silhouette.tres")
## Placeholder protagonist silhouette tint (open-questions.md q3: the player
## has no faction, so a dedicated tint is used instead of a faction color).
const SILHOUETTE_TINT: Color = Color(0.9412, 0.5412, 0.2353) # Jeepney Orange (art bible accent)

@export var tuning: MovementTuning
@export var camera_path: NodePath
@export var mesh_path: NodePath = ^"MeshInstance3D"

## When true, _physics_process ignores player input (e.g. while an interaction
## action is running). Set by ActionRunner/InteractionDetector, not read elsewhere.
var input_locked: bool = false

## Multiplier applied to walk/run/auto-walk speed; set by NeedConsequences
## (e.g. 0.6 while energy is critical, 1.0 otherwise, D3).
var speed_multiplier: float = 1.0

var _camera: Node3D
var _mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("player")
	if not camera_path.is_empty():
		_camera = get_node(camera_path) as Node3D
	if tuning == null:
		tuning = load("res://resources/movement_tuning.tres") as MovementTuning
	if not mesh_path.is_empty():
		_mesh = get_node(mesh_path) as MeshInstance3D
	if _mesh != null:
		_mesh.material_overlay = SilhouetteMaterial
		set_occlusion_silhouette(false)

## Shows/hides the player's occlusion silhouette (Step 21A, world_layout.md
## 3.7); no-op if this instance has no resolved mesh (mesh_path unset/bad).
func set_occlusion_silhouette(occluded: bool) -> void:
	if _mesh == null:
		return
	var alpha: float = 0.6 if occluded else 0.0
	_mesh.set_instance_shader_parameter("tint_color", Color(SILHOUETTE_TINT.r, SILHOUETTE_TINT.g, SILHOUETTE_TINT.b, alpha))

## Moves the player directly toward target_pos (XZ plane) at walk_speed; used by
## the auto-walk-to-interact helper. Returns true once within stop_distance.
func move_toward_point(target_pos: Vector3, stop_distance: float, delta: float) -> bool:
	var to_target: Vector3 = Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
	var distance: float = to_target.length()
	if distance <= stop_distance:
		velocity.x = 0.0
		velocity.z = 0.0
		return true
	var direction: Vector3 = to_target.normalized()
	velocity.x = direction.x * tuning.walk_speed * speed_multiplier
	velocity.z = direction.z * tuning.walk_speed * speed_multiplier
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	return false

func _physics_process(delta: float) -> void:
	if input_locked:
		return
	var raw_input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	raw_input = MovementMath.apply_deadzone(raw_input, ANALOG_DEADZONE)
	var camera_yaw: float = _camera.global_rotation.y if _camera != null else 0.0
	var direction: Vector3 = MovementMath.camera_relative_direction(raw_input, camera_yaw)

	var is_running: bool = Input.is_action_pressed("run")
	var target_speed: float = (tuning.run_speed if is_running else tuning.walk_speed) * speed_multiplier
	var target_velocity: Vector3 = direction * target_speed

	var horizontal_velocity: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal_velocity = MovementMath.approach_velocity(
		horizontal_velocity, target_velocity, tuning.acceleration, tuning.deceleration, delta
	)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
