extends GutTest
## ConditionEvaluator's `debt` condition key (step-11 plan task 4), via
## GameState.debt_total/add_debt against the real debt_sizes.json rules.

var _evaluator: Node
var _state: Node

func before_each() -> void:
	_evaluator = get_node("/root/ConditionEvaluator")
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_debt_gte_false_with_no_debts() -> void:
	assert_false(_evaluator.evaluate({"debt": {"direction": "owed_to_player", "npc": "lola_pacing", "gte": 1}}))

func test_debt_gte_true_once_matching_debt_exists() -> void:
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	assert_true(_evaluator.evaluate({"debt": {"direction": "owed_to_player", "npc": "lola_pacing", "gte": 1}}))

func test_debt_gte_respects_direction() -> void:
	_state.add_debt({"direction": "owed_by_player", "npc": "lola_pacing", "size": "large"})
	assert_false(_evaluator.evaluate({"debt": {"direction": "owed_to_player", "npc": "lola_pacing", "gte": 1}}))
	assert_true(_evaluator.evaluate({"debt": {"direction": "owed_by_player", "npc": "lola_pacing", "gte": 1}}))

func test_debt_gte_threshold_not_met() -> void:
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	var total: int = _state.debt_total("owed_to_player", "lola_pacing")
	assert_false(_evaluator.evaluate({"debt": {"direction": "owed_to_player", "npc": "lola_pacing", "gte": total + 1}}))
