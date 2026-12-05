extends GutTest

var _evaluator: Node
var _state: Node
var _clock: Node

func before_each() -> void:
	_evaluator = get_node("/root/ConditionEvaluator")
	_state = get_node("/root/GameState")
	_clock = get_node("/root/GameClock")
	_state.reset()

func after_each() -> void:
	_state.reset()
	_clock.forced_day_type = ""

func test_null_condition_is_true() -> void:
	assert_true(_evaluator.evaluate(null))

func test_empty_dict_condition_is_true() -> void:
	assert_true(_evaluator.evaluate({}))

func test_flag_key() -> void:
	assert_false(_evaluator.evaluate({"flag": "met_kapitan_gar"}))
	_state.set_flag("met_kapitan_gar")
	assert_true(_evaluator.evaluate({"flag": "met_kapitan_gar"}))

func test_not_flag_key() -> void:
	assert_true(_evaluator.evaluate({"not_flag": "gar_exposed"}))
	_state.set_flag("gar_exposed")
	assert_false(_evaluator.evaluate({"not_flag": "gar_exposed"}))

func test_trust_gte_and_lte() -> void:
	_state.trust = 10
	assert_true(_evaluator.evaluate({"trust_gte": 10}))
	assert_false(_evaluator.evaluate({"trust_gte": 11}))
	assert_true(_evaluator.evaluate({"trust_lte": 10}))
	assert_false(_evaluator.evaluate({"trust_lte": 9}))

func test_influence_gte_and_lte() -> void:
	_state.influence = 20
	assert_true(_evaluator.evaluate({"influence_gte": 20}))
	assert_true(_evaluator.evaluate({"influence_lte": 20}))

func test_faction_gte_and_lte() -> void:
	_state.factions["residents"] = 30
	assert_true(_evaluator.evaluate({"faction": {"id": "residents", "gte": 30}}))
	assert_false(_evaluator.evaluate({"faction": {"id": "residents", "gte": 31}}))
	assert_true(_evaluator.evaluate({"faction": {"id": "residents", "lte": 30}}))

func test_city_gte_and_lte() -> void:
	_state.city["flood_readiness"] = 40.0
	assert_true(_evaluator.evaluate({"city": {"var": "flood_readiness", "gte": 40}}))
	assert_false(_evaluator.evaluate({"city": {"var": "flood_readiness", "gte": 41}}))

func test_has_item() -> void:
	assert_false(_evaluator.evaluate({"has_item": "stamped_clearance"}))
	_state.add_item("stamped_clearance", 1)
	assert_true(_evaluator.evaluate({"has_item": "stamped_clearance"}))

func test_clue() -> void:
	assert_false(_evaluator.evaluate({"clue": "name_on_list"}))
	_state.clues["name_on_list"] = true
	assert_true(_evaluator.evaluate({"clue": "name_on_list"}))

func test_day_type() -> void:
	_clock.forced_day_type = "weekend"
	assert_true(_evaluator.evaluate({"day_type": "weekend"}))
	assert_false(_evaluator.evaluate({"day_type": "weekday"}))

func test_time_between_simple_range() -> void:
	_clock.total_minutes = 18 * 60
	assert_true(_evaluator.evaluate({"time_between": ["18:00", "23:00"]}))
	_clock.total_minutes = 17 * 60 + 59
	assert_false(_evaluator.evaluate({"time_between": ["18:00", "23:00"]}))

func test_time_between_wraps_past_midnight() -> void:
	_clock.total_minutes = 23 * 60 + 30
	assert_true(_evaluator.evaluate({"time_between": ["22:00", "02:00"]}))
	_clock.total_minutes = 1 * 60 + 30
	assert_true(_evaluator.evaluate({"time_between": ["22:00", "02:00"]}))
	_clock.total_minutes = 12 * 60
	assert_false(_evaluator.evaluate({"time_between": ["22:00", "02:00"]}))

func test_season() -> void:
	_clock.total_minutes = 0
	assert_true(_evaluator.evaluate({"season": "dry"}))
	assert_false(_evaluator.evaluate({"season": "rainy"}))

func test_chance_uses_seeded_roll() -> void:
	_state.rng_seed = 1
	var roll: float = _state.next_roll()
	_state.rng_seed = 1
	_state.roll_counter = 0
	assert_eq(_evaluator.evaluate({"chance": roll + 0.01}), true)

func test_all_combinator_requires_every_entry() -> void:
	_state.set_flag("met_kapitan_gar")
	_state.trust = 10
	var cond: Dictionary = {
		"all": [
			{"flag": "met_kapitan_gar"},
			{"not": {"flag": "gar_exposed"}},
			{"trust_gte": 10},
			{"any": [
				{"influence_gte": 20},
				{"faction": {"id": "residents", "gte": 30}},
			]},
		],
	}
	assert_false(_evaluator.evaluate(cond))
	_state.influence = 20
	assert_true(_evaluator.evaluate(cond))

func test_dictionary_with_multiple_keys_requires_all() -> void:
	_state.set_flag("a")
	assert_false(_evaluator.evaluate({"flag": "a", "trust_gte": 5}))
	_state.trust = 5
	assert_true(_evaluator.evaluate({"flag": "a", "trust_gte": 5}))

func test_array_condition_requires_all() -> void:
	_state.set_flag("a")
	_state.trust = 5
	assert_true(_evaluator.evaluate([{"flag": "a"}, {"trust_gte": 5}]))
	assert_false(_evaluator.evaluate([{"flag": "a"}, {"trust_gte": 6}]))

func test_stub_key_returns_false() -> void:
	# job_performance_gte is still a stub — it should return false without crashing.
	assert_false(_evaluator.evaluate({"job_performance_gte": 5}))

func test_npc_state_defaults_to_starting_state_active() -> void:
	assert_true(_evaluator.evaluate({"npc_state": {"npc": "kapitan_gar", "is": "active"}}))
	assert_false(_evaluator.evaluate({"npc_state": {"npc": "kapitan_gar", "is": "hidden"}}))

func test_npc_state_reflects_set_npc_state() -> void:
	_state.set_npc_state("kapitan_gar", "hidden")
	assert_true(_evaluator.evaluate({"npc_state": {"npc": "kapitan_gar", "is": "hidden"}}))
	assert_false(_evaluator.evaluate({"npc_state": {"npc": "kapitan_gar", "is": "active"}}))

func test_npc_trait_gte_and_lte() -> void:
	assert_eq(_state.get_trait("dante_lucero", "bold"), 0.0)
	assert_false(_evaluator.evaluate({"npc_trait": {"npc": "dante_lucero", "trait": "bold", "gte": 0.6}}))
	_state.add_trait("dante_lucero", "bold", 0.8)
	assert_true(_evaluator.evaluate({"npc_trait": {"npc": "dante_lucero", "trait": "bold", "gte": 0.6}}))
	assert_false(_evaluator.evaluate({"npc_trait": {"npc": "dante_lucero", "trait": "bold", "lte": 0.5}}))

func test_quest_key_defaults_to_locked() -> void:
	assert_true(_evaluator.evaluate({"quest": {"id": "demo_quest_xyz", "state": "locked"}}))
	assert_false(_evaluator.evaluate({"quest": {"id": "demo_quest_xyz", "state": "active"}}))

func test_quest_key_reflects_set_quest_state() -> void:
	_state.set_quest_state("demo_quest_xyz", "active")
	assert_true(_evaluator.evaluate({"quest": {"id": "demo_quest_xyz", "state": "active"}}))

func test_npc_relationship_gte_and_lte() -> void:
	assert_eq(_state.get_relationship("jun_jun_pacheco"), 0)
	assert_true(_evaluator.evaluate({"npc_relationship": {"npc": "jun_jun_pacheco", "gte": 0}}))
	_state.add_relationship("jun_jun_pacheco", 15)
	assert_true(_evaluator.evaluate({"npc_relationship": {"npc": "jun_jun_pacheco", "gte": 10}}))
	assert_false(_evaluator.evaluate({"npc_relationship": {"npc": "jun_jun_pacheco", "lte": 10}}))

func test_memory_key() -> void:
	assert_false(_evaluator.evaluate({"memory": {"npc": "lola_pacing", "tag": "helped_store"}}))
	_state.add_memory("lola_pacing", "helped_store")
	assert_true(_evaluator.evaluate({"memory": {"npc": "lola_pacing", "tag": "helped_store"}}))

func test_check_key_success_runs_success_effects() -> void:
	_state.set_flag("knows_clerk_name")
	_state.rng_seed = 1
	var check: Dictionary = {
		"id": "permit_workaround_01",
		"skill": "bureaucracy",
		"stat": "diskarte",
		"difficulty": -100,
		"modifiers": [
			{"when": {"flag": "knows_clerk_name"}, "add": 1},
		],
		"success": [{"add_clue": "stamp_source"}],
		"fail_forward": [{"add_clue": "fallback_clue"}],
	}
	var success: bool = _evaluator.evaluate({"check": check})
	assert_true(success)
	assert_true(_state.clues.has("stamp_source"))

func test_check_key_failure_runs_fail_forward_effects() -> void:
	_state.rng_seed = 1
	var check: Dictionary = {
		"id": "permit_workaround_02",
		"skill": "bureaucracy",
		"stat": "diskarte",
		"difficulty": 100,
		"success": [{"add_clue": "stamp_source"}],
		"fail_forward": [{"add_clue": "fallback_clue"}],
	}
	var success: bool = _evaluator.evaluate({"check": check})
	assert_false(success)
	assert_true(_state.clues.has("fallback_clue"))
	assert_false(_state.clues.has("stamp_source"))
