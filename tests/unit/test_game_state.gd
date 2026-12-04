extends GutTest

var _state: GameStateAutoload

func before_each() -> void:
	_state = GameStateAutoload.new()
	add_child_autofree(_state)

func test_set_flag_and_has_flag() -> void:
	assert_false(_state.has_flag("met_kapitan_gar"))
	_state.set_flag("met_kapitan_gar")
	assert_true(_state.has_flag("met_kapitan_gar"))

func test_set_flag_can_clear() -> void:
	_state.set_flag("met_kapitan_gar", true)
	_state.set_flag("met_kapitan_gar", false)
	assert_false(_state.has_flag("met_kapitan_gar"))

func test_set_flag_emits_flag_set() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_flag("gar_exposed")
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "flag_set", ["gar_exposed", true])

func test_add_item_and_item_count() -> void:
	_state.add_item("stamped_clearance", 2)
	assert_eq(_state.item_count("stamped_clearance"), 2)
	_state.add_item("stamped_clearance", 1)
	assert_eq(_state.item_count("stamped_clearance"), 3)

func test_add_item_floors_at_zero() -> void:
	_state.add_item("stamped_clearance", 1)
	_state.add_item("stamped_clearance", -5)
	assert_eq(_state.item_count("stamped_clearance"), 0)

func test_get_faction_default_zero() -> void:
	assert_eq(_state.get_faction("residents"), 0)
	_state.factions["residents"] = 10
	assert_eq(_state.get_faction("residents"), 10)

func test_set_city_and_get_city() -> void:
	_state.set_city("flood_readiness", 40.0)
	assert_eq(_state.get_city("flood_readiness"), 40.0)

func test_set_city_emits_city_var_changed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_city("flood_readiness", 40.0)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "city_var_changed", ["flood_readiness", 40.0])

func test_next_roll_is_reproducible_after_reset_with_same_seed() -> void:
	_state.rng_seed = 42
	var first: float = _state.next_roll()
	var second: float = _state.next_roll()
	_state.reset()
	_state.rng_seed = 42
	var first_again: float = _state.next_roll()
	var second_again: float = _state.next_roll()
	assert_eq(first, first_again)
	assert_eq(second, second_again)
	assert_ne(first, second)

func test_reset_clears_all_state() -> void:
	_state.set_flag("some_flag")
	_state.add_item("item_a", 2)
	_state.trust = 5
	_state.influence = 5
	_state.factions["residents"] = 10
	_state.city["flood_readiness"] = 40.0
	_state.clues["some_clue"] = true
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	_state.set_promise({"id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday"})
	_state.pinned_connections.append({"from": "a", "to": "b"})
	_state.add_relationship("jun_jun_pacheco", 10)
	_state.add_schedule_override("tonyo_bully", "plays_at_court")
	_state.side_quest_ripples_fired["bullying_court"] = [0]
	_state.start_rumor("rumor_x")
	_state.unlock_service("jeepney_fast_travel")
	_state.events_fired.append("barangay_meeting")
	_state.next_roll()
	_state.reset()
	assert_false(_state.has_flag("some_flag"))
	assert_eq(_state.item_count("item_a"), 0)
	assert_eq(_state.trust, 0)
	assert_eq(_state.influence, 0)
	assert_eq(_state.get_faction("residents"), 0)
	# Step 16: city vars reset to their data/city_state/city_state.json seed
	# (30.0), not to 0.0 (see test_city_state.gd test_reset_seeds_city_from_data).
	assert_eq(_state.get_city("flood_readiness"), 30.0)
	assert_true(_state.clues.is_empty())
	assert_true(_state.debts.is_empty())
	assert_true(_state.promises.is_empty())
	assert_true(_state.pinned_connections.is_empty())
	assert_eq(_state.get_relationship("jun_jun_pacheco"), 0)
	assert_true(_state.active_schedule_overrides.is_empty())
	assert_true(_state.side_quest_ripples_fired.is_empty())
	assert_true(_state.rumors.is_empty())
	assert_true(_state.unlocked_services.is_empty())
	assert_true(_state.events_fired.is_empty())
	assert_eq(_state.roll_counter, 0)

func test_start_rumor_is_idempotent_and_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.start_rumor("rumor_x")
	_state.start_rumor("rumor_x")
	assert_eq(_state.rumors.size(), 1)
	assert_signal_emit_count(get_node("/root/EventBus"), "rumor_started", 1)

func test_set_rumor_reach_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.start_rumor("rumor_x")
	_state.set_rumor_reach("rumor_x", 0.5)
	assert_eq(_state.get_rumor_entry("rumor_x").reach, 0.5)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "rumor_spread", ["rumor_x", 0.5])

func test_believe_rumor_is_once_only() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.start_rumor("rumor_x")
	_state.believe_rumor("rumor_x")
	_state.believe_rumor("rumor_x")
	assert_true(bool(_state.get_rumor_entry("rumor_x").believed))
	assert_signal_emit_count(get_node("/root/EventBus"), "rumor_believed", 1)

func test_correct_rumor_stops_further_correction() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.start_rumor("rumor_x")
	_state.correct_rumor("rumor_x", "correction_a")
	_state.correct_rumor("rumor_x", "correction_b")
	assert_true(bool(_state.get_rumor_entry("rumor_x").corrected))
	assert_signal_emit_count(get_node("/root/EventBus"), "rumor_corrected", 1)

func test_unlock_service_is_idempotent_and_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.unlock_service("jeepney_fast_travel")
	_state.unlock_service("jeepney_fast_travel")
	assert_eq(_state.unlocked_services.size(), 1)
	assert_true(_state.is_service_unlocked("jeepney_fast_travel"))
	assert_signal_emit_count(get_node("/root/EventBus"), "service_unlocked", 1)

func test_get_relationship_default_zero() -> void:
	assert_eq(_state.get_relationship("jun_jun_pacheco"), 0)

func test_add_relationship_accumulates_and_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_relationship("jun_jun_pacheco", 5)
	_state.add_relationship("jun_jun_pacheco", -2)
	assert_eq(_state.get_relationship("jun_jun_pacheco"), 3)
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "relationship_changed", ["jun_jun_pacheco", 3])

func test_add_schedule_override_is_idempotent_and_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_schedule_override("tonyo_bully", "plays_at_court")
	_state.add_schedule_override("tonyo_bully", "plays_at_court")
	assert_eq((_state.active_schedule_overrides["tonyo_bully"] as Array).size(), 1)
	assert_signal_emit_count(get_node("/root/EventBus"), "schedule_overrides_changed", 2)
