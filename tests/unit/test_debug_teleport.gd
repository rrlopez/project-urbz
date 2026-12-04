extends GutTest
## Loads the real tabing_ilog_test district scene and checks EventBus.debug_teleport_requested
## moves the player to the correct location's resolved anchor (Step 8).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child_autofree(_scene)
	# The scene's own _ready() kicks off an async bake + navmesh-sync wait
	# (tabing_ilog_test.gd); wait at least as long here before teleporting.
	for _i in range(25):
		await get_tree().process_frame

func test_teleport_moves_player_to_each_location_anchor() -> void:
	var service: Node = get_node("/root/LocationService")
	var event_bus: Node = get_node("/root/EventBus")
	var player: Node3D = _scene.get_node("Player")
	for location_id in service.get_location_ids():
		var expected: Vector3 = service.get_anchor_position(String(location_id))
		if expected == Vector3.INF:
			# Data-only locations with no LocationArea in this test scene yet
			# (step-13: matibag_office_branch/tabing_ilog_clinic/stamp_clerk_stall,
			# see docs/wiki/open-questions.md) resolve to no position; skip
			# them here the same way an unknown location id is a no-op below.
			continue
		event_bus.debug_teleport_requested.emit(String(location_id))
		assert_almost_eq(player.global_position.x, expected.x, 0.01, String(location_id))
		assert_almost_eq(player.global_position.z, expected.z, 0.01, String(location_id))

func test_teleport_unknown_location_does_not_move_player_or_crash() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	var player: Node3D = _scene.get_node("Player")
	var before_pos: Vector3 = player.global_position
	event_bus.debug_teleport_requested.emit("does_not_exist")
	assert_eq(player.global_position, before_pos)
