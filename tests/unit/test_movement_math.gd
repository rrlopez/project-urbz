extends GutTest

func test_camera_relative_direction_zero_input_is_zero() -> void:
	var dir: Vector3 = MovementMath.camera_relative_direction(Vector2.ZERO, 0.0)
	assert_eq(dir, Vector3.ZERO)

func test_camera_relative_direction_forward_at_zero_yaw() -> void:
	# raw_input.y negative means "up" (forward) per Input.get_vector convention.
	# At yaw 0 the camera's own forward (per follow_camera.gd) is (0, 0, -1).
	var dir: Vector3 = MovementMath.camera_relative_direction(Vector2(0, -1), 0.0)
	assert_almost_eq(dir.x, 0.0, 0.001)
	assert_almost_eq(dir.z, -1.0, 0.001)

func test_camera_relative_direction_right_at_zero_yaw() -> void:
	var dir: Vector3 = MovementMath.camera_relative_direction(Vector2(1, 0), 0.0)
	assert_almost_eq(dir.x, 1.0, 0.001)
	assert_almost_eq(dir.z, 0.0, 0.001)

func test_camera_relative_direction_rotates_with_yaw() -> void:
	# At 90 degree yaw, "forward" (0,-1) should point along -X instead of -Z.
	var dir: Vector3 = MovementMath.camera_relative_direction(Vector2(0, -1), deg_to_rad(90.0))
	assert_almost_eq(dir.x, -1.0, 0.001)
	assert_almost_eq(dir.z, 0.0, 0.001)

func test_camera_relative_direction_diagonal_is_clamped_to_unit_length() -> void:
	var dir: Vector3 = MovementMath.camera_relative_direction(Vector2(1, -1), 0.0)
	assert_almost_eq(dir.length(), 1.0, 0.001)

func test_apply_deadzone_below_threshold_is_zero() -> void:
	var result: Vector2 = MovementMath.apply_deadzone(Vector2(0.1, 0.0), 0.2)
	assert_eq(result, Vector2.ZERO)

func test_apply_deadzone_at_full_deflection_is_full_magnitude() -> void:
	var result: Vector2 = MovementMath.apply_deadzone(Vector2(1.0, 0.0), 0.2)
	assert_almost_eq(result.length(), 1.0, 0.001)

func test_apply_deadzone_scales_between_edge_and_full() -> void:
	var result: Vector2 = MovementMath.apply_deadzone(Vector2(0.6, 0.0), 0.2)
	# (0.6 - 0.2) / (1.0 - 0.2) = 0.5
	assert_almost_eq(result.length(), 0.5, 0.001)

func test_approach_velocity_accelerates_toward_target() -> void:
	var current: Vector3 = Vector3.ZERO
	var target: Vector3 = Vector3(10, 0, 0)
	var result: Vector3 = MovementMath.approach_velocity(current, target, 20.0, 25.0, 0.1)
	assert_almost_eq(result.x, 2.0, 0.001)

func test_approach_velocity_decelerates_when_slowing() -> void:
	var current: Vector3 = Vector3(10, 0, 0)
	var target: Vector3 = Vector3.ZERO
	var result: Vector3 = MovementMath.approach_velocity(current, target, 20.0, 25.0, 0.1)
	assert_almost_eq(result.x, 7.5, 0.001)

func test_approach_velocity_converges_over_multiple_steps() -> void:
	var current: Vector3 = Vector3.ZERO
	var target: Vector3 = Vector3(6.0, 0, 0)
	for i in range(60):
		current = MovementMath.approach_velocity(current, target, 20.0, 25.0, 0.016)
	assert_almost_eq(current.x, 6.0, 0.01)
