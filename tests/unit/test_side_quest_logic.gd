extends GutTest
## Pure SideQuestLogic tests (is_available, solution_allowed/visible_solutions,
## pending_ripples); no autoloads involved (step-14 plan Tests).

func _always(_cond: Variant) -> bool:
	return true

func _never(cond: Variant) -> bool:
	return cond == null

func _flag_matcher(flags: Dictionary) -> Callable:
	return func(cond: Variant) -> bool:
		if cond == null:
			return true
		if (cond as Dictionary).has("flag"):
			return bool(flags.get(String((cond as Dictionary)["flag"]), false))
		return false

func test_is_available_delegates_to_matcher() -> void:
	var quest: Dictionary = {"available_when": {"flag": "x"}}
	assert_true(SideQuestLogic.is_available(quest, _always))
	assert_false(SideQuestLogic.is_available(quest, _never))

func test_solution_allowed_true_when_no_requires_and_not_hidden() -> void:
	var solution: Dictionary = {"id": "involve_teacher"}
	assert_true(SideQuestLogic.solution_allowed(solution, _always))

func test_solution_allowed_false_when_requires_fails() -> void:
	var solution: Dictionary = {"id": "talk_it_out", "requires": {"trust_gte": 10}}
	assert_false(SideQuestLogic.solution_allowed(solution, _never))

func test_solution_allowed_false_when_hidden_until_flag_unset() -> void:
	var solution: Dictionary = {"id": "pick_a_side_badly", "hidden_until": "player_tries_threatening_tonyo"}
	var matcher: Callable = _flag_matcher({})
	assert_false(SideQuestLogic.solution_allowed(solution, matcher))

func test_solution_allowed_true_when_hidden_until_flag_set() -> void:
	var solution: Dictionary = {"id": "pick_a_side_badly", "hidden_until": "player_tries_threatening_tonyo"}
	var matcher: Callable = _flag_matcher({"player_tries_threatening_tonyo": true})
	assert_true(SideQuestLogic.solution_allowed(solution, matcher))

func test_visible_solutions_filters_out_hidden_and_unmet_requires() -> void:
	var quest: Dictionary = {
		"solutions": [
			{"id": "a", "requires": {"trust_gte": 10}},
			{"id": "b"},
			{"id": "c", "hidden_until": "some_flag"},
		],
	}
	var result: Array = SideQuestLogic.visible_solutions(quest, _never)
	assert_eq(result.size(), 1)
	assert_eq(String(result[0].id), "b")

func test_pending_ripples_returns_unfired_matching_indices() -> void:
	var ripples: Array = [
		{"when": {"flag": "a"}},
		{"when": {"flag": "b"}},
	]
	var matcher: Callable = _flag_matcher({"a": true, "b": true})
	assert_eq(SideQuestLogic.pending_ripples(ripples, [], matcher), [0, 1])
	assert_eq(SideQuestLogic.pending_ripples(ripples, [0], matcher), [1])

func test_pending_ripples_skips_unmatched() -> void:
	var ripples: Array = [{"when": {"flag": "a"}}]
	var matcher: Callable = _flag_matcher({})
	assert_eq(SideQuestLogic.pending_ripples(ripples, [], matcher), [])
