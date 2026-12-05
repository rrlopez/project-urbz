extends GutTest
## Scene test (step-21A-plan task 9 "test_occlusion_manager"): a box building
## on the occluder layer directly between the camera and a tracked target
## fades only that building; an unrelated building elsewhere stays unfaded.

var _manager: OcclusionManager
var _player: Node3D
var _camera: Camera3D
var _npcs_root: Node3D
var _near_building: StaticBody3D
var _far_building: StaticBody3D

func before_each() -> void:
	_player = Node3D.new()
	_player.name = "Player"
	add_child_autofree(_player)
	_player.global_position = Vector3.ZERO

	_camera = Camera3D.new()
	add_child_autofree(_camera)
	_camera.global_position = Vector3(0, 0, -10)
	_camera.look_at(Vector3.ZERO, Vector3.UP)

	_npcs_root = Node3D.new()
	add_child_autofree(_npcs_root)

	_near_building = _make_building("near_building", Vector3(0, 0, -5))
	_far_building = _make_building("far_building", Vector3(50, 0, 50))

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

## Builds a StaticBody3D in the `occluder_building` group, on the occluder
## physics layer, with a box collider/mesh at `pos` and a stable building_id.
func _make_building(building_id: String, pos: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = building_id
	add_child_autofree(body)
	body.global_position = pos
	body.add_to_group("occluder_building")
	body.set_meta("building_id", building_id)
	body.set_collision_layer_value(OcclusionManager.OCCLUDER_LAYER, true)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2, 2, 2)
	shape.shape = box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "MeshInstance3D"
	mesh.mesh = BoxMesh.new()
	body.add_child(mesh)
	return body

func test_building_between_player_and_camera_fades() -> void:
	await wait_physics_frames(3)
	_manager._physics_process(1.0)
	var mesh: MeshInstance3D = _near_building.get_node("MeshInstance3D")
	assert_gt(float(mesh.get_instance_shader_parameter("fade")), 0.0)

func test_unrelated_building_elsewhere_stays_unfaded() -> void:
	await wait_physics_frames(3)
	_manager._physics_process(1.0)
	var mesh: MeshInstance3D = _far_building.get_node("MeshInstance3D")
	assert_eq(mesh.get_instance_shader_parameter("fade"), 0.0)

## NPC-triggered fade is temporarily disabled (2026-12-04 playtest bug fix,
## open-questions.md: a building's own stationed NPC sitting just outside
## its footprint self-occluded it regardless of the player's position) - an
## NPC standing exactly where the player was (between the near building and
## the camera) must NOT fade that building, even though the player is now
## elsewhere and OcclusionLogic.select_targets still selects that NPC.
func test_npc_behind_building_does_not_fade_it() -> void:
	_player.global_position = Vector3(100, 0, 100) # far away; no player ray hits anything.
	var npc: Node3D = Node3D.new()
	npc.name = "StandInNpc"
	_npcs_root.add_child(npc)
	npc.global_position = Vector3(0, 0, -5) # same spot the player used in the sibling test above.
	_manager.tuning.max_tracked_npcs = 1

	await wait_physics_frames(3)
	_manager._physics_process(1.0)
	var mesh: MeshInstance3D = _near_building.get_node("MeshInstance3D")
	assert_eq(mesh.get_instance_shader_parameter("fade"), 0.0)
