extends GutTest
## Unit tests for NpcAnchorSpread.resolve_offset_position (Step 21 bug: several
## NPCs sharing a schedule anchor converged on its single point).

func test_lone_npc_is_left_at_the_anchor() -> void:
	var anchor_pos: Vector3 = Vector3(5, 0, 5)
	var result: Vector3 = NpcAnchorSpread.resolve_offset_position(anchor_pos, 0, 1, 1.0)
	assert_eq(result, anchor_pos)

func test_zero_radius_is_a_no_op() -> void:
	var anchor_pos: Vector3 = Vector3(5, 0, 5)
	var result: Vector3 = NpcAnchorSpread.resolve_offset_position(anchor_pos, 1, 3, 0.0)
	assert_eq(result, anchor_pos)

func test_group_is_spread_at_least_half_a_meter_apart() -> void:
	var anchor_pos: Vector3 = Vector3(0, 0, 0)
	var group_size: int = 3
	var positions: Array[Vector3] = []
	for i in range(group_size):
		positions.append(NpcAnchorSpread.resolve_offset_position(anchor_pos, i, group_size, 1.0))
	for i in range(group_size):
		for j in range(group_size):
			if i == j:
				continue
			assert_true(positions[i].distance_to(positions[j]) >= 0.5, "slice %d vs %d too close" % [i, j])

func test_every_slice_keeps_the_anchors_height_and_the_tuned_radius() -> void:
	var anchor_pos: Vector3 = Vector3(2, 1.5, 2)
	for i in range(4):
		var result: Vector3 = NpcAnchorSpread.resolve_offset_position(anchor_pos, i, 4, 1.0)
		assert_eq(result.y, anchor_pos.y)
		assert_almost_eq(Vector3(result.x - anchor_pos.x, 0, result.z - anchor_pos.z).length(), 1.0, 0.01)
