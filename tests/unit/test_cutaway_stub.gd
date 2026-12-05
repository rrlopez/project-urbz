extends GutTest
## OcclusionManager.request_cutaway/release_cutaway (step-21A-plan task 7):
## a cutaway hold keeps a building faded with no tracked target behind it,
## and release_cutaway lets it un-fade once no holds remain.

var _manager: OcclusionManager
var _player: Node3D
var _camera: Camera3D
var _npcs_root: Node3D
var _building: StaticBody3D

func before_each() -> void:
	_player = Node3D.new()
	add_child_autofree(_player)
	_player.global_position = Vector3(100, 0, 100) # far from the building; no ray ever hits it.

	_camera = Camera3D.new()
	add_child_autofree(_camera)
	_camera.global_position = Vector3(100, 0, 90)
	_camera.look_at(Vector3(100, 0, 100), Vector3.UP)

	_npcs_root = Node3D.new()
	add_child_autofree(_npcs_root)

	_building = StaticBody3D.new()
	add_child_autofree(_building)
	_building.add_to_group("occluder_building")
	_building.set_meta("building_id", "cutaway_building")
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "MeshInstance3D"
	mesh.mesh = BoxMesh.new()
	_building.add_child(mesh)

	var tuning: OcclusionTuning = OcclusionTuning.new()
	tuning.ray_heights = PackedFloat32Array([0.0])
	tuning.max_tracked_npcs = 0
	tuning.fade_speed = 10.0
	tuning.fade_alpha = 1.0
	tuning.hold_time = 0.0

	_manager = OcclusionManager.new()
	_manager.tuning = tuning
	add_child_autofree(_manager)
	_manager.player_path = _manager.get_path_to(_player)
	_manager.npcs_path = _manager.get_path_to(_npcs_root)
	_manager.camera_path = _manager.get_path_to(_camera)
	_manager._ready()

func test_cutaway_hold_fades_building_with_no_tracked_target_behind_it() -> void:
	_manager.request_cutaway("cutaway_building")
	await wait_physics_frames(3)
	_manager._physics_process(1.0)
	var mesh: MeshInstance3D = _building.get_node("MeshInstance3D")
	assert_gt(float(mesh.get_instance_shader_parameter("fade")), 0.0)

func test_release_cutaway_lets_building_unfade() -> void:
	_manager.request_cutaway("cutaway_building")
	await wait_physics_frames(3)
	_manager._physics_process(1.0)
	_manager.release_cutaway("cutaway_building")
	_manager._physics_process(1.0)
	var mesh: MeshInstance3D = _building.get_node("MeshInstance3D")
	assert_eq(mesh.get_instance_shader_parameter("fade"), 0.0)
