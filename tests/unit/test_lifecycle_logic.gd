extends GutTest
## Pure LifecycleLogic math: rule_ready (cooldown_days/once) and
## vacancy_candidate (step-15 plan task 1/6).

func test_rule_ready_true_when_never_fired() -> void:
	assert_true(LifecycleLogic.rule_ready({"once": true}, null, 10))
	assert_true(LifecycleLogic.rule_ready({"cooldown_days": 7}, null, 10))

func test_rule_ready_once_never_fires_again() -> void:
	assert_false(LifecycleLogic.rule_ready({"once": true}, 3, 999))

func test_rule_ready_cooldown_blocks_until_elapsed() -> void:
	var rule: Dictionary = {"cooldown_days": 7}
	assert_false(LifecycleLogic.rule_ready(rule, 10, 15))
	assert_false(LifecycleLogic.rule_ready(rule, 10, 16))
	assert_true(LifecycleLogic.rule_ready(rule, 10, 17))

func test_rule_ready_with_no_cooldown_or_once_is_always_ready() -> void:
	assert_true(LifecycleLogic.rule_ready({}, 5, 5))

func test_vacancy_candidate_picks_first_unspawned_inactive() -> void:
	var is_active: Callable = func(_id: String) -> bool: return false
	assert_eq(LifecycleLogic.vacancy_candidate(["a", "b"], [], is_active), "a")

func test_vacancy_candidate_skips_already_spawned() -> void:
	var is_active: Callable = func(_id: String) -> bool: return false
	assert_eq(LifecycleLogic.vacancy_candidate(["a", "b"], ["a"], is_active), "b")

func test_vacancy_candidate_skips_already_active() -> void:
	var is_active: Callable = func(id: String) -> bool: return id == "a"
	assert_eq(LifecycleLogic.vacancy_candidate(["a", "b"], [], is_active), "b")

func test_vacancy_candidate_returns_empty_when_none_qualify() -> void:
	var is_active: Callable = func(_id: String) -> bool: return true
	assert_eq(LifecycleLogic.vacancy_candidate(["a", "b"], [], is_active), "")
