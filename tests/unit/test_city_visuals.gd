extends GutTest
## CityVisuals threshold evaluation and transition-only EventBus emits
## (step16-plan.md task 3).

var _state: Node
var _visuals: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_visuals = get_node("/root/CityVisuals")
	_state.reset()
	_visuals.recompute()

func after_each() -> void:
	_state.reset()
	_visuals.recompute()

func test_evaluate_thresholds_boundary_inclusive() -> void:
	var thresholds: Array = [{"var": "flood_readiness", "lte": 20, "world_state": "drains_clogged_visible"}]
	var result: Dictionary = _visuals.evaluate_thresholds({"flood_readiness": 20.0}, thresholds)
	assert_true(result.get("drains_clogged_visible", false))

func test_evaluate_thresholds_boundary_exclusive_off() -> void:
	var thresholds: Array = [{"var": "flood_readiness", "lte": 20, "world_state": "drains_clogged_visible"}]
	var result: Dictionary = _visuals.evaluate_thresholds({"flood_readiness": 21.0}, thresholds)
	assert_false(result.get("drains_clogged_visible", false))

func test_evaluate_thresholds_ors_across_entries() -> void:
	var thresholds: Array = [
		{"var": "flood_readiness", "lte": 20, "world_state": "shared_state"},
		{"var": "housing_security", "lte": 25, "world_state": "shared_state"},
	]
	var result: Dictionary = _visuals.evaluate_thresholds({"flood_readiness": 90.0, "housing_security": 10.0}, thresholds)
	assert_true(result.get("shared_state", false))

func test_is_active_reflects_seeded_city() -> void:
	# Seeded flood_readiness is 30 (data/city_state/city_state.json): neither
	# drains_clogged_visible (<=20) nor drains_cleared_new_pumps (>=60) active.
	assert_false(_visuals.is_active("drains_clogged_visible"))
	assert_false(_visuals.is_active("drains_cleared_new_pumps"))

func test_crossing_threshold_emits_transition_once() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_city("flood_readiness", 15.0)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "city_world_state_changed", ["drains_clogged_visible", true])
	assert_true(_visuals.is_active("drains_clogged_visible"))

func test_no_emit_when_staying_active() -> void:
	_state.set_city("flood_readiness", 15.0)
	watch_signals(get_node("/root/EventBus"))
	_state.set_city("flood_readiness", 10.0)
	assert_signal_not_emitted(get_node("/root/EventBus"), "city_world_state_changed")

func test_leaving_threshold_emits_false() -> void:
	_state.set_city("flood_readiness", 15.0)
	watch_signals(get_node("/root/EventBus"))
	_state.set_city("flood_readiness", 50.0)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "city_world_state_changed", ["drains_clogged_visible", false])
	assert_false(_visuals.is_active("drains_clogged_visible"))
