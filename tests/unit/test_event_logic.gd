extends GutTest
## EventLogic: trigger_passes, is_convene_time, pick_outcome (ordering and
## chaos fallback), per docs/wiki/plans/step-18.md task 2.

func _always_true(_cond: Variant) -> bool:
	return true

func _always_false(_cond: Variant) -> bool:
	return false

func test_trigger_passes_delegates_to_matcher() -> void:
	var event: Dictionary = {"trigger": {"flag": "x"}}
	assert_true(EventLogic.trigger_passes(event, Callable(self, "_always_true")))
	assert_false(EventLogic.trigger_passes(event, Callable(self, "_always_false")))

func test_is_convene_time_matches_exact_minute_of_day() -> void:
	var event: Dictionary = {"time": "19:00"}
	assert_true(EventLogic.is_convene_time(event, 19 * 60))
	assert_true(EventLogic.is_convene_time(event, 1440 + 19 * 60)) # next day, same minute-of-day
	assert_false(EventLogic.is_convene_time(event, 19 * 60 + 1))

func test_pick_outcome_returns_first_matching_when() -> void:
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var matcher: Callable = Callable(evaluator, "evaluate")
	var state: Node = get_node("/root/GameState")
	state.reset()
	state.trust = 25
	var outcomes: Array = [
		{"id": "community_resists", "when": {"trust_gte": 20}},
		{"id": "deal_brokered", "when": {"influence_gte": 20}},
		{"id": "chaos", "when": {}},
	]
	var outcome: Dictionary = EventLogic.pick_outcome(outcomes, matcher)
	assert_eq(String(outcome.get("id", "")), "community_resists")
	state.reset()

func test_pick_outcome_falls_back_to_chaos_when_no_threshold_met() -> void:
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var matcher: Callable = Callable(evaluator, "evaluate")
	var state: Node = get_node("/root/GameState")
	state.reset()
	var outcomes: Array = [
		{"id": "community_resists", "when": {"trust_gte": 20}},
		{"id": "deal_brokered", "when": {"influence_gte": 20}},
		{"id": "chaos", "when": {}},
	]
	var outcome: Dictionary = EventLogic.pick_outcome(outcomes, matcher)
	assert_eq(String(outcome.get("id", "")), "chaos")
	state.reset()

func test_pick_outcome_returns_empty_when_no_outcomes() -> void:
	var outcome: Dictionary = EventLogic.pick_outcome([], Callable(self, "_always_false"))
	assert_true(outcome.is_empty())
