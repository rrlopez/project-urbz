extends GutTest
## Loads the real tabing_ilog_test district scene and checks every data/locations
## anchor resolves close to its Marker3D and lands on walkable Ground, not a
## building (Step 8 risk: nav map sync delay after a runtime bake).

const LOCATION_ANCHORS: Dictionary = {
	"sari_sari_store": ["counter", "door", "bench"],
	"poso": ["queue_start", "pump"],
	"basketball_court": ["center", "bleachers"],
	"barangay_hall": ["door", "desk"],
	"tricycle_terminal": ["queue", "bay"],
	"player_room": ["bed", "door"],
}

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	# The scene's own _ready() kicks off an async bake + navmesh-sync wait
	# (tabing_ilog_test.gd); wait at least as long here before querying it.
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

func test_every_anchor_resolves_near_marker_on_walkable_ground() -> void:
	var service: Node = get_node("/root/LocationService")
	var space_state: PhysicsDirectSpaceState3D = _scene.get_world_3d().direct_space_state
	for location_id in LOCATION_ANCHORS.keys():
		for anchor_name in LOCATION_ANCHORS[location_id]:
			var marker: Marker3D = _find_marker(String(location_id), String(anchor_name))
			assert_not_null(marker, "missing Marker3D for %s/%s" % [location_id, anchor_name])
			var resolved: Vector3 = service.get_anchor_position(String(location_id), String(anchor_name))
			assert_almost_eq(resolved.x, marker.global_position.x, 0.1, "%s/%s x" % [location_id, anchor_name])
			assert_almost_eq(resolved.z, marker.global_position.z, 0.1, "%s/%s z" % [location_id, anchor_name])

			var from: Vector3 = Vector3(resolved.x, resolved.y + 5.0, resolved.z)
			var to: Vector3 = Vector3(resolved.x, resolved.y - 5.0, resolved.z)
			var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
			var result: Dictionary = space_state.intersect_ray(params)
			assert_true(result.has("collider"), "expected a raycast hit for %s/%s" % [location_id, anchor_name])
			var collider_path: String = String((result.get("collider") as Node).get_path())
			assert_true(collider_path.contains("Ground"), "expected a Ground hit for %s/%s, got %s" % [location_id, anchor_name, collider_path])
			assert_false(collider_path.contains("Buildings"), "anchor %s/%s landed on a building: %s" % [location_id, anchor_name, collider_path])

func _find_marker(location_id: String, anchor_name: String) -> Marker3D:
	for area in _scene.get_node("Locations").get_children():
		if (area as LocationArea).location_id == location_id:
			return area.get_node(anchor_name) as Marker3D
	return null
