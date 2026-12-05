extends GutTest
## OcclusionTuning defaults and the checked-in .tres resource load correctly
## (step-21A-plan task 2).

func test_defaults_match_placeholder_values() -> void:
	var tuning: OcclusionTuning = OcclusionTuning.new()
	assert_eq(tuning.fade_alpha, 1.0)
	assert_eq(tuning.fade_speed, 4.0)
	assert_eq(tuning.hold_time, 0.4)
	assert_eq(tuning.max_tracked_npcs, 3)
	assert_eq(tuning.target_height, 1.8)
	assert_eq(tuning.ray_heights.size(), 3)

func test_tres_resource_loads_as_occlusion_tuning() -> void:
	var tuning: OcclusionTuning = load("res://resources/occlusion/occlusion_tuning.tres") as OcclusionTuning
	assert_not_null(tuning)
	assert_eq(tuning.max_tracked_npcs, 3)
