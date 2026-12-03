extends GutTest
## GameState.add_trust/add_influence/add_faction update state and emit
## EventBus signals (step-11 plan task 1).

var _state: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_add_trust_updates_and_emits() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_trust(5)
	assert_eq(_state.trust, 5)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "trust_changed", [5])
	_state.add_trust(-2)
	assert_eq(_state.trust, 3)

func test_add_influence_updates_and_emits() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_influence(10)
	assert_eq(_state.influence, 10)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "influence_changed", [10])

func test_add_faction_updates_and_emits() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_faction("residents", 7)
	assert_eq(_state.get_faction("residents"), 7)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "faction_changed", ["residents", 7])
	_state.add_faction("residents", 3)
	assert_eq(_state.get_faction("residents"), 10)

func test_faction_ids_const_matches_canon_five() -> void:
	assert_eq(GameStateAutoload.FACTION_IDS.size(), 5)
	for faction_id in ["residents", "machine", "business", "media", "church_civil"]:
		assert_true(GameStateAutoload.FACTION_IDS.has(faction_id))
