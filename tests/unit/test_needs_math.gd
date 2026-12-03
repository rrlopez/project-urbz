extends GutTest

var _defs: Array = [
	{"id": "hunger", "start": 70, "decay_per_hour": 4, "critical": 15},
	{"id": "energy", "start": 80, "decay_per_hour": 3, "critical": 10},
]

func test_apply_decay_uses_each_needs_own_rate() -> void:
	var values: Dictionary = {"hunger": 70.0, "energy": 80.0}
	var result: Dictionary = NeedsMath.apply_decay(values, _defs, 2)
	assert_eq(result["hunger"], 62.0)
	assert_eq(result["energy"], 74.0)

func test_apply_decay_clamps_at_zero() -> void:
	var values: Dictionary = {"hunger": 5.0, "energy": 80.0}
	var result: Dictionary = NeedsMath.apply_decay(values, _defs, 10)
	assert_eq(result["hunger"], 0.0)

func test_apply_delta_clamps_at_hundred() -> void:
	var values: Dictionary = {"hunger": 90.0}
	var result: Dictionary = NeedsMath.apply_delta(values, "hunger", 30.0)
	assert_eq(result["hunger"], 100.0)

func test_apply_delta_leaves_other_needs_untouched() -> void:
	var values: Dictionary = {"hunger": 50.0, "energy": 80.0}
	var result: Dictionary = NeedsMath.apply_delta(values, "hunger", 10.0)
	assert_eq(result["energy"], 80.0)

func test_apply_delta_missing_need_is_noop() -> void:
	var values: Dictionary = {"hunger": 50.0}
	var result: Dictionary = NeedsMath.apply_delta(values, "nonexistent", 10.0)
	assert_eq(result, values)

func test_clamp_value_bounds() -> void:
	assert_eq(NeedsMath.clamp_value(150.0), 100.0)
	assert_eq(NeedsMath.clamp_value(-20.0), 0.0)
	assert_eq(NeedsMath.clamp_value(42.0), 42.0)

func test_is_critical_at_or_below_threshold() -> void:
	assert_true(NeedsMath.is_critical(15.0, 15.0))
	assert_true(NeedsMath.is_critical(10.0, 15.0))
	assert_false(NeedsMath.is_critical(16.0, 15.0))

func test_effect_to_delta_action_shape() -> void:
	var delta: Dictionary = NeedsMath.effect_to_delta({"need": "hunger", "amount": 30})
	assert_eq(delta, {"need": "hunger", "amount": 30.0})

func test_effect_to_delta_need_delta_shape() -> void:
	var delta: Dictionary = NeedsMath.effect_to_delta({"need_delta": {"need": "peace", "amount": 2}})
	assert_eq(delta, {"need": "peace", "amount": 2.0})

func test_effect_to_delta_unknown_shape_returns_empty() -> void:
	var delta: Dictionary = NeedsMath.effect_to_delta({"add_pesos": 50})
	assert_true(delta.is_empty())
