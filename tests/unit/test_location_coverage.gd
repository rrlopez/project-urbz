extends GutTest
## Loads the real tabing_ilog_test district scene and checks every
## data/locations id (not just a hardcoded subset) resolves to a finite
## position on walkable Ground, not Vector3.INF (Step 21 bug: matibag_office_branch,
## tabing_ilog_clinic and stamp_clerk_stall had data/locations entries but no
## LocationArea/Marker3D in the scene, so rex_matibag and clerk_ningning's
## home_location anchor resolved to Vector3.INF and they never moved off their
## spawn-default position, which happened to be the player's spawn point).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	for _i in range(1050):
		await get_tree().process_frame
	# The scene's own _ready() (tabing_ilog_test.gd) already spawned its NPCs
	# via the REAL /root/NpcDirector singleton; this script doesn't need them,
	# and leaving them around is what caused freed-node references in the
	# real autoload's own bookkeeping once this scene is torn down below.
	get_node("/root/NpcDirector")._despawn_district("tabing_ilog")

## queue_free() only defers removal: some of _scene's own child nodes (e.g.
## the Kuwaderno UI panel) stay connected to real autoload signals
## (GameState, EventBus) in the window before that removal finishes, and the
## very next test script's before_each can fire one of those signals
## immediately, hitting a handler on a node that's mid-teardown ("outside the
## active scene tree"). Wait for the free to actually happen before moving on
## (also settles NavigationServer3D's shared default map before the next
## script's own bake, e.g. test_location_service.gd's small fixture).
func after_each() -> void:
	_scene.queue_free()
	for _i in range(10):
		await get_tree().process_frame

func test_every_data_location_resolves_to_a_finite_walkable_anchor() -> void:
	var location_service: Node = get_node("/root/LocationService")
	var space_state: PhysicsDirectSpaceState3D = _scene.get_world_3d().direct_space_state
	for location_id_variant in location_service.get_location_ids():
		var location_id: String = String(location_id_variant)
		var resolved: Vector3 = location_service.get_anchor_position(location_id)
		assert_true(resolved != Vector3.INF, "%s resolved to Vector3.INF (missing LocationArea/Marker3D in the scene)" % location_id)
		if resolved == Vector3.INF:
			continue
		var from: Vector3 = Vector3(resolved.x, resolved.y + 5.0, resolved.z)
		var to: Vector3 = Vector3(resolved.x, resolved.y - 5.0, resolved.z)
		var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		var result: Dictionary = space_state.intersect_ray(params)
		assert_true(result.has("collider"), "expected a raycast hit under %s's anchor" % location_id)
		var collider_path: String = String((result.get("collider") as Node).get_path())
		assert_true(collider_path.contains("Ground"), "expected %s's anchor to stand on Ground, got %s" % [location_id, collider_path])
		assert_false(collider_path.contains("Buildings"), "%s's anchor is inside a building: %s" % [location_id, collider_path])

## Step 21 bug hypotheses (a)/(c) ruled out: confirms no LocationArea, Marker3D
## or NpcCharacter is ever a descendant of the Player (which would make it
## move with the player), in the real scene tree, not just NpcDirector's own
## bookkeeping.
func test_no_location_area_marker_or_npc_is_a_descendant_of_the_player() -> void:
	var player: Node = _scene.get_node("Player")
	_assert_no_forbidden_descendant(player)

func _assert_no_forbidden_descendant(node: Node) -> void:
	for child in node.get_children():
		assert_false(child is LocationArea, "%s (LocationArea) is a descendant of the Player" % child.get_path())
		assert_false(child is Marker3D, "%s (Marker3D) is a descendant of the Player" % child.get_path())
		assert_false(child is NpcCharacter, "%s (NpcCharacter) is a descendant of the Player" % child.get_path())
		_assert_no_forbidden_descendant(child)
