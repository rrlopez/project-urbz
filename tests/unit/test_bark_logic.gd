extends GutTest
## Pure BarkLogic tests (cooldown gating, per-entry independence, matching); no autoloads involved.

func _always_true(_cond: Variant) -> bool:
	return true

func test_is_ready_true_when_never_fired() -> void:
	assert_true(BarkLogic.is_ready(-2147483648, 100, 30))

func test_is_ready_false_before_cooldown_elapses() -> void:
	assert_false(BarkLogic.is_ready(100, 110, 30))

func test_is_ready_true_once_cooldown_elapses() -> void:
	assert_true(BarkLogic.is_ready(100, 130, 30))

func test_pick_bark_returns_first_matching_ready_entry() -> void:
	var barks: Array = [
		{"when": {}, "lines": ["a.01"], "cooldown_min": 30},
		{"when": {}, "lines": ["b.01"], "cooldown_min": 30},
	]
	var result: Dictionary = BarkLogic.pick_bark(barks, _always_true, {}, 0, 0.0)
	assert_eq(result.index, 0)
	assert_eq(result.line_key, "a.01")

func test_pick_bark_unmatched_entry_is_skipped() -> void:
	var barks: Array = [
		{"when": {"flag": "never"}, "lines": ["a.01"], "cooldown_min": 30},
		{"when": {}, "lines": ["b.01"], "cooldown_min": 30},
	]
	var matcher: Callable = func(cond: Variant) -> bool: return cond.is_empty()
	var result: Dictionary = BarkLogic.pick_bark(barks, matcher, {}, 0, 0.0)
	assert_eq(result.index, 1)
	assert_eq(result.line_key, "b.01")

func test_pick_bark_blocked_until_cooldown_elapsed() -> void:
	var barks: Array = [{"when": {}, "lines": ["a.01"], "cooldown_min": 30}]
	var last_fired: Dictionary = {"0": 100}
	assert_eq(BarkLogic.pick_bark(barks, _always_true, last_fired, 110, 0.0), {}, "still on cooldown")
	var result: Dictionary = BarkLogic.pick_bark(barks, _always_true, last_fired, 130, 0.0)
	assert_eq(result.index, 0)

func test_pick_bark_cooldowns_are_independent_per_entry() -> void:
	var barks: Array = [
		{"when": {}, "lines": ["a.01"], "cooldown_min": 30},
		{"when": {}, "lines": ["b.01"], "cooldown_min": 30},
	]
	var last_fired: Dictionary = {"0": 100} # entry 0 still on cooldown at minute 110, entry 1 never fired
	var result: Dictionary = BarkLogic.pick_bark(barks, _always_true, last_fired, 110, 0.0)
	assert_eq(result.index, 1)
	assert_eq(result.line_key, "b.01")

func test_pick_bark_picks_line_by_roll() -> void:
	var barks: Array = [{"when": {}, "lines": ["a.01", "a.02", "a.03"], "cooldown_min": 30}]
	assert_eq(BarkLogic.pick_bark(barks, _always_true, {}, 0, 0.0).line_key, "a.01")
	assert_eq(BarkLogic.pick_bark(barks, _always_true, {}, 0, 0.99).line_key, "a.03")

func test_pick_bark_returns_empty_when_nothing_matches() -> void:
	var barks: Array = [{"when": {"flag": "never"}, "lines": ["a.01"], "cooldown_min": 30}]
	var matcher: Callable = func(_cond: Variant) -> bool: return false
	assert_eq(BarkLogic.pick_bark(barks, matcher, {}, 0, 0.0), {})
