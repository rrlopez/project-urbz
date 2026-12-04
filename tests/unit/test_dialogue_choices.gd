extends GutTest
## DialogueLogic.visible_choices + effects behavior for choices (requires hides
## a choice; end vs next), exercised against the real ConditionEvaluator so
## `requires`/`flag` actually gate like production data would.

func before_each() -> void:
	get_node("/root/GameState").reset()

func test_requires_hides_choice_until_flag_is_set() -> void:
	var choices: Array = [
		{"text_key": "a", "requires": {"flag": "has_key"}},
		{"text_key": "b"},
	]
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	var result: Array = DialogueLogic.visible_choices(choices, matcher)
	assert_eq(result.size(), 1, "requires should hide the gated choice")
	assert_eq(result[0].text_key, "b")
	get_node("/root/GameState").set_flag("has_key")
	result = DialogueLogic.visible_choices(choices, matcher)
	assert_eq(result.size(), 2, "requires should show the choice once its flag is set")

func test_set_flag_effect_sets_the_flag() -> void:
	get_node("/root/EffectRunner").run([{"set_flag": "met_someone"}])
	assert_true(get_node("/root/GameState").has_flag("met_someone"))

func test_relationship_delta_effect_is_live_not_stubbed() -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	watch_signals(get_node("/root/EventBus"))
	get_node("/root/EffectRunner").run([{"relationship_delta": {"npc": "lola_pacing", "amount": 5}}])
	assert_signal_emitted(get_node("/root/EventBus"), "relationship_changed")
	assert_eq(state.get_relationship("lola_pacing"), 5)
	state.reset()

func test_end_true_branch_has_no_next() -> void:
	var branch: Dictionary = {"text_key": "pc.leave", "end": true}
	var result: Dictionary = DialogueLogic.resolve_node(branch, func(_c: Variant) -> bool: return true)
	assert_true(result.end)
	assert_eq(result.next, "")

func test_next_branch_is_not_an_end() -> void:
	var branch: Dictionary = {"text_key": "lola.menu", "next": "work"}
	var result: Dictionary = DialogueLogic.resolve_node(branch, func(_c: Variant) -> bool: return true)
	assert_false(result.end)
	assert_eq(result.next, "work")
