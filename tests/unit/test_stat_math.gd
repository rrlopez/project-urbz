extends GutTest
## Unit tests for StatMath (scripts/core/stat_math.gd).
## Requires DataRegistry autoload (registers stats.json).

func test_apply_creation_baseline_all_stats() -> void:
	# masipag gives sipag+2; no free points spent
	var stats: Dictionary = StatMath.apply_creation("masipag", {})
	assert_eq(stats.get("sipag"), 4)   # baseline 2 + trait_bonus 2
	assert_eq(stats.get("diskarte"), 2)
	assert_eq(stats.get("pakikisama"), 2)
	assert_eq(stats.get("talino"), 2)
	assert_eq(stats.get("tapang"), 2)
	assert_eq(stats.get("tibay"), 2)

func test_apply_creation_palakaibigan_gives_pakikisama_bonus() -> void:
	var stats: Dictionary = StatMath.apply_creation("palakaibigan", {})
	assert_eq(stats.get("pakikisama"), 4)
	assert_eq(stats.get("sipag"), 2)

func test_apply_creation_free_points_added() -> void:
	var stats: Dictionary = StatMath.apply_creation("masipag", {"diskarte": 2, "talino": 1})
	assert_eq(stats.get("diskarte"), 4)  # 2 + 2 free
	assert_eq(stats.get("talino"), 3)    # 2 + 1 free

func test_apply_creation_clamps_at_max() -> void:
	# Give 20 free points to one stat — should clamp at 10
	var stats: Dictionary = StatMath.apply_creation("masipag", {"sipag": 20})
	assert_eq(stats.get("sipag"), 10)

func test_apply_creation_clamps_at_min() -> void:
	# Give negative free points — still min 1
	var stats: Dictionary = StatMath.apply_creation("masipag", {"diskarte": -99})
	assert_gte(stats.get("diskarte"), 1)

func test_apply_creation_empty_trait_no_bonus() -> void:
	var stats: Dictionary = StatMath.apply_creation("", {})
	for stat_id in stats.keys():
		assert_eq(stats[stat_id], 2)

func test_can_spend_gp_below_max() -> void:
	assert_true(StatMath.can_spend_gp(9))

func test_can_spend_gp_at_max_returns_false() -> void:
	assert_false(StatMath.can_spend_gp(10))
