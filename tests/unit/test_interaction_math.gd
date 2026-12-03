extends GutTest

func test_pick_nearest_picks_closest_in_front() -> void:
	var candidates: Array = [Vector3(0, 0, -1), Vector3(0, 0, -0.5)]
	var index: int = InteractionMath.pick_nearest(Vector3.ZERO, Vector3(0, 0, -1), candidates, 2.0, 120.0)
	assert_eq(index, 1)

func test_pick_nearest_excludes_behind_player() -> void:
	var candidates: Array = [Vector3(0, 0, 1)]
	var index: int = InteractionMath.pick_nearest(Vector3.ZERO, Vector3(0, 0, -1), candidates, 2.0, 120.0)
	assert_eq(index, -1)

func test_pick_nearest_excludes_out_of_radius() -> void:
	var candidates: Array = [Vector3(0, 0, -5)]
	var index: int = InteractionMath.pick_nearest(Vector3.ZERO, Vector3(0, 0, -1), candidates, 2.0, 120.0)
	assert_eq(index, -1)

func test_pick_nearest_returns_minus_one_when_no_candidates() -> void:
	var index: int = InteractionMath.pick_nearest(Vector3.ZERO, Vector3(0, 0, -1), [], 2.0, 120.0)
	assert_eq(index, -1)

func test_pick_nearest_ties_keep_first_index() -> void:
	var candidates: Array = [Vector3(0, 0, -1), Vector3(-0.0001, 0, -1)]
	var index: int = InteractionMath.pick_nearest(Vector3.ZERO, Vector3(0, 0, -1), candidates, 2.0, 120.0)
	assert_eq(index, 0)

func test_is_far_true_beyond_threshold() -> void:
	assert_true(InteractionMath.is_far(1.5, 1.2))

func test_is_far_false_within_threshold() -> void:
	assert_false(InteractionMath.is_far(1.0, 1.2))

func test_hold_progress_zero_at_start() -> void:
	assert_almost_eq(InteractionMath.hold_progress(0.0, 1.0), 0.0, 0.001)

func test_hold_progress_full_at_required() -> void:
	assert_almost_eq(InteractionMath.hold_progress(1.0, 1.0), 1.0, 0.001)

func test_hold_progress_clamped_above_required() -> void:
	assert_almost_eq(InteractionMath.hold_progress(2.0, 1.0), 1.0, 0.001)
