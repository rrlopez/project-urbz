class_name PlayerController
extends CharacterBody3D
## Direct, camera-relative player movement (keyboard + controller). Gravity, soft
## wall/prop collision via move_and_slide, run as a hold modifier. Math delegated
## to MovementMath; tuning values loaded from a MovementTuning resource.

const ANALOG_DEADZONE: float = 0.2
const GRAVITY: float = 9.8

@export var tuning: MovementTuning
@export var camera_path: NodePath

var _camera: Node3D

func _ready() -> void:
	if not camera_path.is_empty():
		_camera = get_node(camera_path) as Node3D
	if tuning == null:
		tuning = load("res://resources/movement_tuning.tres") as MovementTuning

func _physics_process(delta: float) -> void:
	var raw_input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	raw_input = MovementMath.apply_deadzone(raw_input, ANALOG_DEADZONE)
	var camera_yaw: float = _camera.global_rotation.y if _camera != null else 0.0
	var direction: Vector3 = MovementMath.camera_relative_direction(raw_input, camera_yaw)

	var is_running: bool = Input.is_action_pressed("run")
	var target_speed: float = tuning.run_speed if is_running else tuning.walk_speed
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
