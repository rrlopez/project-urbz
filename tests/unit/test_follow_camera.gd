extends GutTest

var _camera: FollowCamera
var _target: Node3D

func before_each() -> void:
	_camera = FollowCamera.new()
	_target = Node3D.new()
	add_child_autofree(_target)
	add_child_autofree(_camera)
	_camera.target_path = _camera.get_path_to(_target)

func test_clamp_zoom_respects_bounds() -> void:
	_camera.zoom_min = 8.0
	_camera.zoom_max = 24.0
	assert_eq(_camera.clamp_zoom(2.0), 8.0)
	assert_eq(_camera.clamp_zoom(100.0), 24.0)
	assert_eq(_camera.clamp_zoom(16.0), 16.0)

func test_compute_offset_at_45_pitch_has_equal_height_and_horizontal() -> void:
	_camera.pitch_deg = 45.0
	_camera.yaw_deg = 0.0
	_camera.distance = 10.0
	var offset: Vector3 = _camera.compute_offset()
	assert_almost_eq(offset.y, 10.0 * sin(deg_to_rad(45.0)), 0.001)
	var horizontal_len: float = Vector2(offset.x, offset.z).length()
	assert_almost_eq(horizontal_len, offset.y, 0.001)

func test_projection_is_orthogonal_after_ready() -> void:
	_target.global_position = Vector3.ZERO
	_camera._ready()
	assert_eq(_camera.projection, Camera3D.PROJECTION_ORTHOGONAL)

func test_follow_converges_toward_target() -> void:
	_target.global_position = Vector3.ZERO
	_camera._ready()
	_target.global_position = Vector3(20, 0, 20)
	var initial_distance: float = _camera.global_position.distance_to(_target.global_position)
	for i in range(60):
		_camera._process(0.016)
	var final_distance: float = _camera.global_position.distance_to(_target.global_position)
	assert_true(final_distance < initial_distance)
