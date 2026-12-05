extends GutTest
## Tests for stat_gte / stat_lte / skill_gte / skill_lte / has_perk / has_title
## conditions added in Step 21a (scripts/core/condition_evaluator.gd).

var _eval: ConditionEvaluatorAutoload

func before_each() -> void:
	# Reset the autoload state so tests are independent.
	var gs: GameStateAutoload = get_node("/root/GameState") as GameStateAutoload
	gs.stats = {}
	gs.skills = {}
	gs.perks = []
	gs.titles = []
	_eval = ConditionEvaluatorAutoload.new()
	add_child_autofree(_eval)

func test_stat_gte_passes_when_stat_at_or_above() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["diskarte"] = 5
	var result: bool = _eval.evaluate({"stat_gte": {"stat": "diskarte", "value": 5}})
	assert_true(result)

func test_stat_gte_fails_when_stat_below() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["diskarte"] = 3
	var result: bool = _eval.evaluate({"stat_gte": {"stat": "diskarte", "value": 5}})
	assert_false(result)

func test_stat_lte_passes_when_stat_at_or_below() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["tapang"] = 4
	var result: bool = _eval.evaluate({"stat_lte": {"stat": "tapang", "value": 4}})
	assert_true(result)

func test_stat_lte_fails_when_stat_above() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["tapang"] = 7
	var result: bool = _eval.evaluate({"stat_lte": {"stat": "tapang", "value": 4}})
	assert_false(result)

func test_skill_gte_passes_when_skill_at_or_above() -> void:
	(get_node("/root/GameState") as GameStateAutoload).skills["cooking"] = {"level": 3, "xp": 0.0}
	var result: bool = _eval.evaluate({"skill_gte": {"skill": "cooking", "value": 3}})
	assert_true(result)

func test_skill_gte_fails_when_skill_below() -> void:
	(get_node("/root/GameState") as GameStateAutoload).skills["cooking"] = {"level": 2, "xp": 0.0}
	var result: bool = _eval.evaluate({"skill_gte": {"skill": "cooking", "value": 3}})
	assert_false(result)

func test_skill_lte_passes_when_skill_at_or_below() -> void:
	(get_node("/root/GameState") as GameStateAutoload).skills["repairs"] = {"level": 2, "xp": 0.0}
	var result: bool = _eval.evaluate({"skill_lte": {"skill": "repairs", "value": 3}})
	assert_true(result)

func test_skill_gte_missing_skill_treated_as_level_zero() -> void:
	# A skill not in the dict is treated as level 0
	var result: bool = _eval.evaluate({"skill_gte": {"skill": "fishing", "value": 1}})
	assert_false(result)

func test_has_perk_true_when_owned() -> void:
	(get_node("/root/GameState") as GameStateAutoload).perks.append("thrifty_cook")
	assert_true(_eval.evaluate({"has_perk": "thrifty_cook"}))

func test_has_perk_false_when_not_owned() -> void:
	assert_false(_eval.evaluate({"has_perk": "thrifty_cook"}))

func test_has_title_true_when_earned() -> void:
	(get_node("/root/GameState") as GameStateAutoload).titles.append("suki_ng_palengke")
	assert_true(_eval.evaluate({"has_title": "suki_ng_palengke"}))

func test_has_title_false_when_not_earned() -> void:
	assert_false(_eval.evaluate({"has_title": "suki_ng_palengke"}))
