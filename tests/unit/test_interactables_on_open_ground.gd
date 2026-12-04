extends GutTest
## Loads the real tabing_ilog_test district scene and checks every Interactable
## stands on open Ground, not inside a Buildings collider (Step 21 bug: Bed
## was placed inside the BarangayHallBuilding box, data unaffected).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child_autofree(_scene)
	for _i in range(25):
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
