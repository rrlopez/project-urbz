extends GutTest

var _state: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_get_trait_defaults_to_zero_for_unknown_npc() -> void:
	assert_eq(_state.get_trait("nonexistent_npc", "bold"), 0.0)

func test_get_trait_lazily_seeds_from_npc_data() -> void:
	assert_eq(_state.get_trait("lola_pacing", "trusting"), 0.6)

func test_npc_with_no_traits_field_defaults_to_zero() -> void:
	assert_eq(_state.get_trait("jun_jun_pacheco", "trusting"), 0.0)

func test_add_trait_adds_amount() -> void:
	_state.add_trait("lola_pacing", "trusting", 0.1)
	assert_almost_eq(_state.get_trait("lola_pacing", "trusting"), 0.7, 0.0001)

func test_add_trait_clamps_to_trait_limits() -> void:
	_state.add_trait("lola_pacing", "loyal", 0.5)
	assert_eq(_state.get_trait("lola_pacing", "loyal"), 1.0)
	_state.add_trait("lola_pacing", "bitter", -1.0)
	assert_eq(_state.get_trait("lola_pacing", "bitter"), 0.0)

func test_add_trait_emits_npc_trait_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_trait("lola_pacing", "trusting", 0.1)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "npc_trait_changed", ["lola_pacing", "trusting", 0.7])

func test_reset_clears_traits() -> void:
	_state.add_trait("lola_pacing", "trusting", 0.1)
	_state.reset()
	assert_eq(_state.get_trait("lola_pacing", "trusting"), 0.6)

func test_add_memory_adds_tag_with_defaults() -> void:
	_state.add_memory("lola_pacing", "helped_store")
	assert_true(_state.has_memory("lola_pacing", "helped_store"))
	var memory: Dictionary = _state.get_memories("lola_pacing")[0]
	assert_eq(memory.weight, 1.0)
	assert_eq(memory.public, false)

func test_add_memory_duplicate_tag_refreshes_not_stacks() -> void:
	_state.add_memory("lola_pacing", "helped_store", 1.0, false)
	_state.add_memory("lola_pacing", "helped_store", 3.0, true)
	var memories: Array = _state.get_memories("lola_pacing")
	assert_eq(memories.size(), 1)
	assert_eq(memories[0].weight, 3.0)
	assert_eq(memories[0].public, true)

func test_add_memory_emits_npc_memory_added() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_memory("lola_pacing", "helped_store")
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "npc_memory_added", ["lola_pacing", "helped_store"])

func test_has_memory_false_when_absent() -> void:
	assert_false(_state.has_memory("lola_pacing", "helped_store"))

func test_decay_memories_removes_at_min_weight() -> void:
	_state.add_memory("lola_pacing", "helped_store", 0.01, false)
	_state.decay_memories(1)
	assert_false(_state.has_memory("lola_pacing", "helped_store"))

func test_decay_memories_reduces_weight_without_removing() -> void:
	_state.add_memory("lola_pacing", "helped_store", 1.0, false)
	_state.decay_memories(7)
	assert_almost_eq(float(_state.get_memories("lola_pacing")[0].weight), 0.75, 0.001)

func test_get_active_modifiers_reflects_current_traits() -> void:
	assert_false(_state.get_active_modifiers("lola_pacing").has("avoid_public_blocks"))
	_state.add_trait("lola_pacing", "afraid", 0.5)
	assert_true(_state.get_active_modifiers("lola_pacing").has("avoid_public_blocks"))

func test_reset_clears_memories() -> void:
	_state.add_memory("lola_pacing", "helped_store")
	_state.reset()
	assert_false(_state.has_memory("lola_pacing", "helped_store"))
