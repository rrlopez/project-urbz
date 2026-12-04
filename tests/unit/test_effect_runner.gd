extends GutTest

var _runner: Node
var _state: Node

func before_each() -> void:
	_runner = get_node("/root/EffectRunner")
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	var dialogue_runner: Node = get_node("/root/DialogueRunner")
	if bool(dialogue_runner.get("is_open")):
		dialogue_runner.end()
	_state.reset()

func test_set_flag_effect() -> void:
	_runner.run_one({"set_flag": "store_saved_from_demolition"})
	assert_true(_state.has_flag("store_saved_from_demolition"))

func test_add_trust_effect() -> void:
	_runner.run_one({"add_trust": 5})
	assert_eq(_state.trust, 5)

func test_add_influence_effect() -> void:
	_runner.run_one({"add_influence": -2})
	assert_eq(_state.influence, -2)

func test_faction_delta_effect() -> void:
	_runner.run_one({"faction_delta": {"id": "residents", "amount": 10}})
	assert_eq(_state.get_faction("residents"), 10)
	_runner.run_one({"faction_delta": {"id": "residents", "amount": 5}})
	assert_eq(_state.get_faction("residents"), 15)

func test_city_delta_effect() -> void:
	# community_cohesion seeds at 50.0 (data/city_state/city_state.json, Step 16).
	_runner.run_one({"city_delta": {"var": "community_cohesion", "amount": 3}})
	assert_eq(_state.get_city("community_cohesion"), 53.0)

func test_give_item_effect() -> void:
	_runner.run_one({"give_item": {"id": "stamped_clearance", "qty": 1}})
	assert_eq(_state.item_count("stamped_clearance"), 1)

func test_add_clue_effect() -> void:
	_runner.run_one({"add_clue": "name_on_list"})
	assert_true(_state.clues.has("name_on_list"))

func test_add_debt_effect() -> void:
	_runner.run_one({"add_debt": {"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"}})
	assert_eq(_state.debts.size(), 1)
	assert_eq(_state.debts[0].npc, "lola_pacing")

func test_set_promise_effect() -> void:
	_runner.run_one({"set_promise": {"id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9}})
	assert_eq(_state.promises.size(), 1)
	assert_eq(_state.promises[0].state, "open")

func test_run_applies_effects_in_order() -> void:
	_runner.run([
		{"set_flag": "store_saved_from_demolition"},
		{"add_trust": 5},
		{"add_influence": -2},
	])
	assert_true(_state.has_flag("store_saved_from_demolition"))
	assert_eq(_state.trust, 5)
	assert_eq(_state.influence, -2)

func test_trait_delta_effect() -> void:
	_runner.run_one({"trait_delta": {"npc": "dante_lucero", "trait": "bold", "amount": 0.2}})
	assert_eq(_state.get_trait("dante_lucero", "bold"), 0.2)

func test_add_memory_effect() -> void:
	_runner.run_one({"add_memory": {"npc": "lola_pacing", "tag": "helped_store"}})
	assert_true(_state.has_memory("lola_pacing", "helped_store"))

func test_add_memory_effect_defaults_weight_and_public() -> void:
	_runner.run_one({"add_memory": {"npc": "lola_pacing", "tag": "helped_store"}})
	var memory: Dictionary = _state.get_memories("lola_pacing")[0]
	assert_eq(memory.weight, 1.0)
	assert_eq(memory.public, false)

func test_set_npc_state_effect_is_live() -> void:
	_runner.run_one({"set_npc_state": {"npc": "kapitan_gar", "state": "hidden", "until_flag": "gar_scandal_over"}})
	assert_eq(_state.get_npc_state("kapitan_gar"), "hidden")
	assert_eq(String(_state.get_npc_state_entry("kapitan_gar").until_flag), "gar_scandal_over")

func test_move_npc_home_effect_is_live() -> void:
	_runner.run_one({"move_npc_home": {"npc": "lola_pacing", "location": "resettlement_site_north"}})
	assert_eq(_state.get_npc_home("lola_pacing"), "resettlement_site_north")

func test_spawn_npc_effect_is_live() -> void:
	get_node("/root/DataRegistry").load_all()
	_runner.run_one({"spawn_npc": "migrant_family_a"})
	assert_true(_state.is_spawned("migrant_family_a"))
	assert_eq(_state.get_npc_state("migrant_family_a"), "active")

func test_play_event_effect_emits_play_event_requested() -> void:
	watch_signals(get_node("/root/EventBus"))
	_runner.run_one({"play_event": "barangay_meeting"})
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "play_event_requested", ["barangay_meeting"])

func test_stub_keys_run_without_error() -> void:
	var stub_effects: Array = [
		{"unlock_district": "palengke_row"},
		{"add_skill_xp": {"skill": "cooking", "amount": 12}},
		{"add_stat": {"stat": "tapang", "amount": 1}},
		{"set_skill_level": {"skill": "cooking", "level": 3}},
		{"add_growth_points": 1},
		{"add_perk": "lutong_bahay"},
		{"start_job": {"id": "carinderia_dishwasher"}},
		{"promote_job": {"track": "food_service"}},
		{"quit_job": {"track": "food_service"}},
		{"fire_from_job": {"track": "food_service", "reason_key": "job.fired.late"}},
		{"add_job_performance": {"job": "carinderia_cook", "amount": 5}},
		{"add_title": "suki_ng_palengke"},
		{"add_pesos": 120},
	]
	_runner.run(stub_effects)
	pass_test("all stub effects ran without error")

func test_start_quest_effect_transitions_locked_to_active() -> void:
	_runner.run_one({"start_quest": "demo_quest_xyz"})
	assert_eq(_state.get_quest_state("demo_quest_xyz"), "active")

func test_relationship_delta_effect_is_live() -> void:
	_runner.run_one({"relationship_delta": {"npc": "lola_pacing", "amount": 10}})
	assert_eq(_state.get_relationship("lola_pacing"), 10)
	_runner.run_one({"relationship_delta": {"npc": "lola_pacing", "amount": -3}})
	assert_eq(_state.get_relationship("lola_pacing"), 7)

func test_add_schedule_override_effect_is_live_for_a_real_override() -> void:
	get_node("/root/DataRegistry").load_all()
	_runner.run_one({"add_schedule_override": {"npc": "tonyo_bully", "override_id": "plays_at_court"}})
	assert_true((_state.active_schedule_overrides.get("tonyo_bully", []) as Array).has("plays_at_court"))

func test_add_schedule_override_effect_warns_on_unknown_npc_and_does_not_crash() -> void:
	_runner.run_one({"add_schedule_override": {"npc": "no_such_npc", "override_id": "whatever"}})
	assert_false(_state.active_schedule_overrides.has("no_such_npc"))

func test_add_schedule_override_effect_warns_on_unknown_override_id_and_does_not_crash() -> void:
	get_node("/root/DataRegistry").load_all()
	_runner.run_one({"add_schedule_override": {"npc": "lola_pacing", "override_id": "not_a_real_override"}})
	assert_false((_state.active_schedule_overrides.get("lola_pacing", []) as Array).has("not_a_real_override"))

func test_start_quest_effect_noop_when_already_active() -> void:
	_runner.run_one({"start_quest": "demo_quest_xyz"})
	_state.quest_progress["demo_quest_xyz"]["objective_index"] = 5
	_runner.run_one({"start_quest": "demo_quest_xyz"})
	assert_eq(_state.get_quest_state("demo_quest_xyz"), "active")
	assert_eq(int(_state.quest_progress["demo_quest_xyz"]["objective_index"]), 5)

func test_set_quest_state_effect_sets_state() -> void:
	_runner.run_one({"set_quest_state": {"id": "demo_quest_xyz", "state": "done"}})
	assert_eq(_state.get_quest_state("demo_quest_xyz"), "done")

func test_start_rumor_effect_is_live() -> void:
	get_node("/root/DataRegistry").load_all()
	_runner.run_one({"start_rumor": "rumor_barker_knows_all_routes"})
	assert_false(_state.get_rumor_entry("rumor_barker_knows_all_routes").is_empty())

func test_unlock_service_effect_is_live() -> void:
	_runner.run_one({"unlock_service": "jeepney_fast_travel"})
	assert_true(_state.is_service_unlocked("jeepney_fast_travel"))

func test_stub_key_emits_effect_stubbed() -> void:
	watch_signals(get_node("/root/EventBus"))
	_runner.run_one({"add_pesos": 50})
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "effect_stubbed", ["add_pesos"])

func test_unknown_key_push_warns_without_error() -> void:
	_runner.run_one({"totally_unknown_effect": 1})
	pass_test("unknown effect key did not error")

func test_check_success_vs_fail_forward_with_forced_roll() -> void:
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	_state.rng_seed = 1
	var success_check: Dictionary = {
		"id": "forced_success",
		"skill": "bureaucracy",
		"stat": "diskarte",
		"difficulty": -100,
		"success": [{"add_clue": "success_clue"}],
		"fail_forward": [{"add_clue": "fail_clue"}],
	}
	assert_true(evaluator.run_check(success_check, 0, 0))
	assert_true(_state.clues.has("success_clue"))
	_state.reset()
	var fail_check: Dictionary = {
		"id": "forced_fail",
		"skill": "bureaucracy",
		"stat": "diskarte",
		"difficulty": 100,
		"success": [{"add_clue": "success_clue"}],
		"fail_forward": [{"add_clue": "fail_clue"}],
	}
	assert_false(evaluator.run_check(fail_check, 0, 0))
	assert_true(_state.clues.has("fail_clue"))
	assert_false(_state.clues.has("success_clue"))
