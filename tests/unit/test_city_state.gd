extends GutTest
## GameState city-variable seeding/clamping and the `city_delta` effect/`city`
## condition (step16-plan.md task 2).

var _state: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_reset_seeds_city_from_data() -> void:
	assert_eq(_state.get_city("housing_security"), 55.0)
	assert_eq(_state.get_city("flood_readiness"), 30.0)
	assert_eq(_state.get_city("corruption_level"), 70.0)
	assert_eq(_state.get_city("community_cohesion"), 50.0)
	assert_eq(_state.get_city("economic_health"), 45.0)
	assert_eq(_state.get_city("information_climate"), 40.0)

func test_set_city_clamps_below_zero() -> void:
	_state.set_city("flood_readiness", -5.0)
	assert_eq(_state.get_city("flood_readiness"), 0.0)

func test_set_city_clamps_above_hundred() -> void:
	_state.set_city("flood_readiness", 130.0)
	assert_eq(_state.get_city("flood_readiness"), 100.0)

func test_set_city_emits_clamped_value() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_city("flood_readiness", 130.0)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "city_var_changed", ["flood_readiness", 100.0])

func test_city_delta_via_effect_runner_clamps() -> void:
	var effect_runner: Node = get_node("/root/EffectRunner")
	effect_runner.run_one({"city_delta": {"var": "flood_readiness", "amount": -1000.0}})
	assert_eq(_state.get_city("flood_readiness"), 0.0)

func test_city_condition_after_seeding() -> void:
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	assert_true(evaluator.evaluate({"city": {"var": "corruption_level", "gte": 60}}))
	assert_false(evaluator.evaluate({"city": {"var": "corruption_level", "lte": 60}}))
