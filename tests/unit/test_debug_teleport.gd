extends GutTest
## Loads the real tabing_ilog_test district scene and checks EventBus.debug_teleport_requested
## moves the player to the correct location's resolved anchor (Step 8).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	# The scene's own _ready() kicks off an async bake + navmesh-sync wait
	# (tabing_ilog_test.gd); wait at least as long here before teleporting.
	for _i in range(1050):
		await get_tree().process_frame
	# The scene's own _ready() already spawned NPCs via the REAL /root/NpcDirector
	# singleton; this script doesn't need them, and leaving them around taints
	# the real autoload's bookkeeping with freed-node references once this
	# scene is torn down below.
	get_node("/root/NpcDirector")._despawn_district("tabing_ilog")

## queue_free() only defers removal: some of _scene's own child nodes (e.g.
## the Kuwaderno UI panel) stay connected to real autoload signals in the
## window before that removal finishes, and the very next test script's
## before_each can fire one of those signals immediately, hitting a handler
## on a node that's mid-teardown. Wait for the free to actually happen
## (also settles NavigationServer3D's shared default map before the next
## script's own bake).
func after_each() -> void:
	_scene.queue_free()
	for _i in range(10):
		await get_tree().process_frame

func test_teleport_moves_player_to_each_location_anchor() -> void:
	var service: Node = get_node("/root/LocationService")
	var event_bus: Node = get_node("/root/EventBus")
	var player: Node3D = _scene.get_node("Player")
	for location_id in service.get_location_ids():
		var expected: Vector3 = service.get_anchor_position(String(location_id))
		if expected == Vector3.INF:
			# Defensive: every data/locations id currently has a matching
			# LocationArea in this scene (Step 21 fixed the last gaps -
			# matibag_office_branch/tabing_ilog_clinic/stamp_clerk_stall), but
			# skip the same way an unknown location id is a no-op below if a
			# future location is ever added to data without one.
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
