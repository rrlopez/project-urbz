extends GutTest

const LabScenarioLogic = preload("res://scripts/debug/lab_scenario_logic.gd")

func test_passing_scenario_need_lte() -> void:
	var scenario: Dictionary = {
		"id": "test_pass",
		"asserts": [{"need_lte": {"need": "hunger", "value": 100.0}}]
	}
	var ctx: Dictionary = {"needs": {"hunger": 80.0}}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, ctx)
	assert_true(result["passed"])
	assert_eq((result["failures"] as Array).size(), 0)

func test_failing_scenario_need_lte() -> void:
	var scenario: Dictionary = {
		"id": "test_fail",
		"asserts": [{"need_lte": {"need": "hunger", "value": 10.0}}]
	}
	var ctx: Dictionary = {"needs": {"hunger": 50.0}}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, ctx)
	assert_false(result["passed"])
	assert_eq((result["failures"] as Array).size(), 1)

func test_passing_scenario_need_gte() -> void:
	var scenario: Dictionary = {
		"id": "test_gte_pass",
		"asserts": [{"need_gte": {"need": "rest", "value": 20.0}}]
	}
	var ctx: Dictionary = {"needs": {"rest": 50.0}}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, ctx)
	assert_true(result["passed"])

func test_failing_scenario_need_gte() -> void:
	var scenario: Dictionary = {
		"id": "test_gte_fail",
		"asserts": [{"need_gte": {"need": "rest", "value": 80.0}}]
	}
	var ctx: Dictionary = {"needs": {"rest": 10.0}}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, ctx)
	assert_false(result["passed"])

func test_unknown_assert_fails() -> void:
	var scenario: Dictionary = {
		"id": "test_unknown",
		"asserts": [{"not_a_real_assert": {}}]
	}
	var ctx: Dictionary = {}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, ctx)
	assert_false(result["passed"])

func test_empty_asserts_passes() -> void:
	var scenario: Dictionary = {"id": "test_empty", "asserts": []}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, {})
	assert_true(result["passed"])

func test_result_carries_id() -> void:
	var scenario: Dictionary = {"id": "my_id", "asserts": []}
	var result: Dictionary = LabScenarioLogic.run_scenario(scenario, {})
	assert_eq(String(result["id"]), "my_id")
