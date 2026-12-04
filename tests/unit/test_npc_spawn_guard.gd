extends GutTest
## Unit tests for NpcSpawnGuard.resolve_safe_position (Step 21 bug: an NPC's
## resolved schedule anchor landed on the player's exact spawn position).

func test_leaves_position_unchanged_when_already_far_enough() -> void:
	var anchor_pos: Vector3 = Vector3(10, 0, 10)
	var player_pos: Vector3 = Vector3(0, 0, 0)
	var result: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, 1.5)
	assert_eq(result, anchor_pos)

func test_pushes_position_out_to_min_distance_when_too_close() -> void:
	var anchor_pos: Vector3 = Vector3(0, 0, 0)
	var player_pos: Vector3 = Vector3(0, 0, 0)
	var result: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, 1.5)
	assert_almost_eq(result.distance_to(player_pos), 1.5, 0.01)

func test_pushed_position_keeps_the_anchors_direction_from_the_player() -> void:
	var player_pos: Vector3 = Vector3(5, 0, 5)
	var anchor_pos: Vector3 = Vector3(5.2, 0, 5.0)
	var result: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, 1.5)
	assert_almost_eq(result.distance_to(player_pos), 1.5, 0.01)
	assert_gt(result.x, player_pos.x)

func test_pushed_position_keeps_the_anchors_height() -> void:
	var anchor_pos: Vector3 = Vector3(0, 2.5, 0)
	var player_pos: Vector3 = Vector3(0, 0, 0)
	var result: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, 1.5)
	assert_eq(result.y, 2.5)

func test_zero_min_distance_is_a_no_op() -> void:
	var anchor_pos: Vector3 = Vector3(0, 0, 0)
	var player_pos: Vector3 = Vector3(0, 0, 0)
	var result: Vector3 = NpcSpawnGuard.resolve_safe_position(anchor_pos, player_pos, 0.0)
	assert_eq(result, anchor_pos)
