extends GutTest

func test_score_adds_skill_half_stat_and_mods() -> void:
	assert_eq(CheckMath.score(5, 4, 0), 7)
	assert_eq(CheckMath.score(5, 5, 0), 7)
	assert_eq(CheckMath.score(5, 4, 2), 9)
	assert_eq(CheckMath.score(0, 0, -1), -1)

func test_chance_formula_worked_example() -> void:
	assert_almost_eq(CheckMath.chance(8, 4), 0.82, 0.0001)
	assert_almost_eq(CheckMath.chance(4, 4), 0.5, 0.0001)
	assert_almost_eq(CheckMath.chance(0, 4), 0.18, 0.0001)

func test_chance_clamps_high_and_low() -> void:
	assert_eq(CheckMath.chance(100, 0), 0.95)
	assert_eq(CheckMath.chance(0, 100), 0.05)

func test_label_boundaries() -> void:
	assert_eq(CheckMath.label(0.34), "risky")
	assert_eq(CheckMath.label(0.35), "even")
	assert_eq(CheckMath.label(0.55), "even")
	assert_eq(CheckMath.label(0.56), "likely")
	assert_eq(CheckMath.label(0.8), "likely")
	assert_eq(CheckMath.label(0.81), "safe")
