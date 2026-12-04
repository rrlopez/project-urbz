extends GutTest
## Loads the real tabing_ilog_test district scene and checks every Interactable
## stands on open Ground, not inside a Buildings collider (Step 21 bug: Bed
## was placed inside the BarangayHallBuilding box, data unaffected).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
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

func test_every_interactable_is_on_open_ground() -> void:
	var space_state: PhysicsDirectSpaceState3D = _scene.get_world_3d().direct_space_state
	for interactable in _scene.get_node("Interactables").get_children():
		var pos: Vector3 = (interactable as Node3D).global_position
		var from: Vector3 = Vector3(pos.x, pos.y + 10.0, pos.z)
		var to: Vector3 = Vector3(pos.x, pos.y - 1.0, pos.z)
		var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		var result: Dictionary = space_state.intersect_ray(params)
		assert_true(result.has("collider"), "expected a raycast hit under %s" % interactable.name)
		var collider_path: String = String((result.get("collider") as Node).get_path())
		assert_true(collider_path.contains("Ground"), "expected %s to stand on Ground, got %s" % [interactable.name, collider_path])
		assert_false(collider_path.contains("Buildings"), "%s is inside a building: %s" % [interactable.name, collider_path])
