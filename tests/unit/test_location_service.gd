extends GutTest

var _service: Node

func before_each() -> void:
	_service = get_node("/root/LocationService")

func test_get_location_ids_lists_all_six_tabing_ilog_locations() -> void:
	var ids: PackedStringArray = _service.get_location_ids()
	for expected_id in ["sari_sari_store", "poso", "basketball_court", "barangay_hall", "tricycle_terminal", "player_room"]:
		assert_true(ids.has(expected_id), "expected '%s' in %s" % [expected_id, ids])

func test_get_anchor_names_matches_data() -> void:
	assert_eq(_service.get_anchor_names("poso"), PackedStringArray(["queue_start", "pump"]))
	assert_eq(_service.get_anchor_names("player_room"), PackedStringArray(["bed", "door"]))

func test_has_location_true_for_known_false_for_unknown() -> void:
	assert_true(_service.has_location("poso"))
	assert_false(_service.has_location("does_not_exist"))

func test_get_anchor_position_unknown_location_returns_inf() -> void:
	assert_eq(_service.get_anchor_position("does_not_exist"), Vector3.INF)

func test_get_anchor_position_unknown_anchor_returns_inf() -> void:
	assert_eq(_service.get_anchor_position("poso", "no_such_anchor"), Vector3.INF)

func test_register_areas_resolves_marker_positions() -> void:
	var fixture: Node3D = load("res://tests/fixtures/location_service_fixture.tscn").instantiate()
	add_child_autofree(fixture)
	_service.register_areas(fixture.get_node("Locations"))

	var region: NavigationRegion3D = fixture.get_node("NavigationRegion3D")
	await get_tree().process_frame
	region.bake_navigation_mesh(false)
	# Poll the actual query instead of the shared map's iteration id: in the
	# test suite, many unrelated scenes' NavigationRegion3D's share one
	# process-wide default navigation map, so an unrelated scene's bake can
	# bump the iteration id before this fixture's own geometry has synced
	# (map_get_closest_point keeps returning (0,0,0) until it has, per
	# godot-api-notes.md's Step 8 entry).
	var pump_pos: Vector3 = _service.get_anchor_position("poso", "pump")
	var waited: int = 0
	while pump_pos == Vector3.ZERO and waited < 1050:
		await get_tree().process_frame
		pump_pos = _service.get_anchor_position("poso", "pump")
		waited += 1
	assert_almost_eq(pump_pos.x, 2.0, 0.1)
	assert_almost_eq(pump_pos.z, 5.0, 0.1)

	var default_pos: Vector3 = _service.get_anchor_position("poso")
	var queue_pos: Vector3 = _service.get_anchor_position("poso", "queue_start")
	assert_eq(default_pos, queue_pos, "empty anchor should resolve to the first data anchor ('queue_start')")
