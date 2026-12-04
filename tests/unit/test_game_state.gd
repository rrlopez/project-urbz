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

## Simulates the JSON round trip (to_save -> JSON.parse_string(JSON.stringify(...))
## -> from_save), since that's how SaveManager actually uses these, and every
## numeric save field risks silently becoming a float along the way.
func test_to_save_from_save_round_trips_through_json() -> void:
	_state.trust = 12
	_state.influence = 4
	_state.add_item("stamped_clearance", 2)
	_state.set_flag("met_kapitan_gar")
	_state.factions["residents"] = 15
	_state.city["flood_readiness"] = 40.0
	_state.set_quest_state("web_act1_clearance", "active")
	_state.quest_progress["web_act1_clearance"] = {"objective_index": 1, "objective_started_day": 3}
	_state.quest_timers.append({"quest_id": "web_act1_clearance", "timer_id": "t1", "start_day": 2})
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small", "due_day": 9})
	_state.set_promise({"id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9})
	_state.add_clue("name_on_list")
	_state.pinned_connections.append({"from": "name_on_list", "to": "matibag_network"})
	_state.add_trait("lola_pacing", "generous", 0.5)
	_state.add_memory("lola_pacing", "helped_with_flood", 0.8, true)
	_state.add_relationship("jun_jun_pacheco", 7)
	_state.add_schedule_override("tonyo_bully", "plays_at_court")
	_state.set_npc_state("lola_pacing", "hidden", "lola_recovered")
	_state.set_npc_home("lola_pacing", "clinic")
	_state.spawn_npc("migrant_family_a")
	_state.side_quest_ripples_fired["bullying_court"] = [0, 1]
	_state.start_rumor("rumor_x")
	_state.set_rumor_reach("rumor_x", 0.3)
	_state.unlock_service("jeepney_fast_travel")
	_state.events_fired.append("barangay_meeting")
	_state.world_rules_fired["new_migrants_after_typhoon"] = 5
	_state.life_events_fired["lola_pacing:lola_hospitalized_after_flood"] = true
	_state.vacancy_days["barangay_captain"] = 2
	_state.filled_vacancies["barangay_captain"] = "vergara_rep"
	_state.rng_seed = 42
	_state.roll_counter = 3

	var saved: Dictionary = _state.to_save()
	var round_tripped: Variant = JSON.parse_string(JSON.stringify(saved))

	var fresh: GameStateAutoload = GameStateAutoload.new()
	add_child_autofree(fresh)
	fresh.from_save(round_tripped as Dictionary)

	assert_eq(fresh.trust, 12)
	assert_eq(fresh.influence, 4)
	assert_eq(fresh.item_count("stamped_clearance"), 2)
	assert_true(fresh.has_flag("met_kapitan_gar"))
	assert_eq(fresh.get_faction("residents"), 15)
	assert_eq(fresh.get_city("flood_readiness"), 40.0)
	assert_eq(fresh.get_quest_state("web_act1_clearance"), "active")
	assert_eq(fresh.quest_progress["web_act1_clearance"], {"objective_index": 1, "objective_started_day": 3})
	assert_eq(fresh.quest_timers, [{"quest_id": "web_act1_clearance", "timer_id": "t1", "start_day": 2}])
	assert_eq(fresh.debt_total("owed_to_player", "lola_pacing"), _state.debt_total("owed_to_player", "lola_pacing"))
	assert_eq((fresh.promises[0] as Dictionary).id, "p_001")
	assert_true(fresh.clues.has("name_on_list"))
	assert_eq(fresh.pinned_connections, [{"from": "name_on_list", "to": "matibag_network"}])
	assert_eq(fresh.get_trait("lola_pacing", "generous"), _state.get_trait("lola_pacing", "generous"))
	assert_true(fresh.has_memory("lola_pacing", "helped_with_flood"))
	assert_eq(fresh.get_relationship("jun_jun_pacheco"), 7)
	assert_true((fresh.active_schedule_overrides.get("tonyo_bully", []) as Array).has("plays_at_court"))
	assert_eq(fresh.get_npc_state("lola_pacing"), "hidden")
	assert_eq(fresh.get_npc_state_entry("lola_pacing").until_flag, "lola_recovered")
	assert_eq(fresh.get_npc_home("lola_pacing"), "clinic")
	assert_true(fresh.is_spawned("migrant_family_a"))
	assert_eq(fresh.side_quest_ripples_fired["bullying_court"], [0, 1])
	assert_almost_eq(fresh.get_rumor_entry("rumor_x").reach, 0.3, 0.001)
	assert_true(fresh.is_service_unlocked("jeepney_fast_travel"))
	assert_true(fresh.events_fired.has("barangay_meeting"))
	assert_eq(fresh.world_rules_fired["new_migrants_after_typhoon"], 5)
	assert_true(bool(fresh.life_events_fired.get("lola_pacing:lola_hospitalized_after_flood", false)))
	assert_eq(fresh.vacancy_days["barangay_captain"], 2)
	assert_eq(fresh.filled_vacancies["barangay_captain"], "vergara_rep")
	assert_eq(fresh.rng_seed, 42)
	assert_eq(fresh.roll_counter, 3)
	assert_eq(fresh.get_next_debt_number(), _state.get_next_debt_number())
