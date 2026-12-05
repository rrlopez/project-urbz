extends GutTest
## Unit tests for SkillMath (scripts/core/skill_math.gd). Pure static math;
## no autoload dependency except xp_to_level_up which requires DataRegistry.

func test_xp_gain_baseline_no_bonuses() -> void:
	# linked_stat=3, talino=0, day_actions=0 → stat_mult=1.0, talino_mult=1.0, dim=1.0
	var result: float = SkillMath.xp_gain(10.0, 3, 0, 0)
	assert_almost_eq(result, 10.0, 0.001)

func test_xp_gain_linked_stat_bonus() -> void:
	# linked_stat=5: stat_mult = 1 + 0.05*(5-3) = 1.1
	var result: float = SkillMath.xp_gain(10.0, 5, 0, 0)
	assert_almost_eq(result, 11.0, 0.001)

func test_xp_gain_talino_bonus() -> void:
	# talino=5: talino_mult = 1 + 5*0.04 = 1.2
	var result: float = SkillMath.xp_gain(10.0, 3, 5, 0)
	assert_almost_eq(result, 12.0, 0.001)

func test_xp_gain_diminishing_returns_kicks_in_at_3() -> void:
	# day_actions=2 (3rd use, 0-indexed) → still full value
	var full: float = SkillMath.xp_gain(10.0, 3, 0, 2)
	assert_almost_eq(full, 10.0, 0.001)
	# day_actions=3 (4th use) → reduced
	var reduced: float = SkillMath.xp_gain(10.0, 3, 0, 3)
	assert_almost_eq(reduced, 2.5, 0.001)

func test_xp_gain_linked_stat_below_3_no_negative_bonus() -> void:
	# linked_stat=1: max(0, 1-3)=0 → stat_mult=1.0 (no penalty)
	var result: float = SkillMath.xp_gain(10.0, 1, 0, 0)
	assert_almost_eq(result, 10.0, 0.001)

func test_mentor_required_above_6_without_unlock() -> void:
	assert_false(SkillMath.mentor_required(5, false))
	assert_false(SkillMath.mentor_required(6, false))
	assert_true(SkillMath.mentor_required(7, false))
	assert_true(SkillMath.mentor_required(10, false))

func test_mentor_required_lifted_with_unlock() -> void:
	assert_false(SkillMath.mentor_required(10, true))

func test_gp_milestone_levels() -> void:
	assert_true(SkillMath.gp_milestone(3))
	assert_true(SkillMath.gp_milestone(6))
	assert_true(SkillMath.gp_milestone(9))
	assert_false(SkillMath.gp_milestone(1))
	assert_false(SkillMath.gp_milestone(5))

func test_check_score_formula() -> void:
	# score = skill_level + floor(stat/2) + modifiers
	assert_eq(SkillMath.check_score(3, 4, 0), 5)   # 3 + 2 + 0
	assert_eq(SkillMath.check_score(3, 5, 1), 6)   # 3 + 2 + 1
	assert_eq(SkillMath.check_score(0, 0, -1), -1) # 0 + 0 + (-1)

func test_check_chance_clamped() -> void:
	# perfect score >> difficulty: should be 0.95
	assert_almost_eq(SkillMath.check_chance(100, 0), 0.95, 0.001)
	# terrible score << difficulty: should be 0.05
	assert_almost_eq(SkillMath.check_chance(0, 100), 0.05, 0.001)
	# equal score and difficulty: 0.5
	assert_almost_eq(SkillMath.check_chance(5, 5), 0.5, 0.001)

func test_check_label_risky() -> void:
	assert_eq(SkillMath.check_label(0.3), "Risky")

func test_check_label_even() -> void:
	assert_eq(SkillMath.check_label(0.5), "Even")

func test_check_label_likely() -> void:
	assert_eq(SkillMath.check_label(0.7), "Likely")

func test_check_label_safe() -> void:
	assert_eq(SkillMath.check_label(0.9), "Safe")
