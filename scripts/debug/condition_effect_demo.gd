extends Node
## Debug scene (scenes/debug/condition_effect_demo.tscn). On _ready, runs a
## fixed list of sample conditions and effects through ConditionEvaluator/
## EffectRunner and prints PASS/FAIL per case, so the engine's behavior can be
## eyeballed without writing a GUT test for every combination (Step 6, D16.7:
## content debugging tool).

func _ready() -> void:
	_run_cases()

## Runs every sample case in order, printing PASS/FAIL per case.
func _run_cases() -> void:
	var state: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var effect_runner: Node = get_node("/root/EffectRunner")
	state.reset()

	_check("null condition is true", evaluator.evaluate(null), true)
	_check("empty dict condition is true", evaluator.evaluate({}), true)

	_check("flag unset is false", evaluator.evaluate({"flag": "met_kapitan_gar"}), false)
	state.set_flag("met_kapitan_gar")
	_check("flag set is true", evaluator.evaluate({"flag": "met_kapitan_gar"}), true)
	_check("not_flag of unset flag is true", evaluator.evaluate({"not_flag": "gar_exposed"}), true)

	state.trust = 10
	_check("trust_gte 10 when trust=10 is true", evaluator.evaluate({"trust_gte": 10}), true)
	_check("trust_lte 9 when trust=10 is false", evaluator.evaluate({"trust_lte": 9}), false)

	state.influence = 20
	_check("influence_gte 20 when influence=20 is true", evaluator.evaluate({"influence_gte": 20}), true)

	state.factions["residents"] = 30
	_check("faction residents gte 30 is true", evaluator.evaluate({"faction": {"id": "residents", "gte": 30}}), true)

	state.city["flood_readiness"] = 40.0
	_check("city flood_readiness gte 40 is true", evaluator.evaluate({"city": {"var": "flood_readiness", "gte": 40}}), true)

	_check("has_item without item is false", evaluator.evaluate({"has_item": "stamped_clearance"}), false)
	state.add_item("stamped_clearance", 1)
	_check("has_item with item is true", evaluator.evaluate({"has_item": "stamped_clearance"}), true)

	state.clues["name_on_list"] = true
	_check("clue collected is true", evaluator.evaluate({"clue": "name_on_list"}), true)

	var clock: Node = get_node("/root/GameClock")
	clock.forced_day_type = "weekend"
	_check("day_type weekend matches forced override", evaluator.evaluate({"day_type": "weekend"}), true)
	_check("day_type weekday does not match forced weekend", evaluator.evaluate({"day_type": "weekday"}), false)
	clock.forced_day_type = ""

	clock.total_minutes = 23 * 60 + 30
	_check("time_between 22:00-02:00 wraps past midnight (23:30)", evaluator.evaluate({"time_between": ["22:00", "02:00"]}), true)
	clock.total_minutes = 12 * 60
	_check("time_between 22:00-02:00 excludes noon", evaluator.evaluate({"time_between": ["22:00", "02:00"]}), false)

	clock.total_minutes = 0
	_check("season dry on day 1 (Jan 1)", evaluator.evaluate({"season": "dry"}), true)

	_check("npc_trait condition reads GameState.get_trait (default 0.0, below 0.6)", evaluator.evaluate({"npc_trait": {"npc": "dante_lucero", "trait": "bold", "gte": 0.6}}), false)
	state.add_trait("dante_lucero", "bold", 0.8)
	_check("npc_trait condition is true once trait_delta/add_trait raises it past gte", evaluator.evaluate({"npc_trait": {"npc": "dante_lucero", "trait": "bold", "gte": 0.6}}), true)

	# Nesting: all/any/not combinators, verbatim-shaped s1 sample.
	var nested_cond: Dictionary = {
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
	_check("nested all/any/not sample passes", evaluator.evaluate(nested_cond), true)
	state.set_flag("gar_exposed")
	_check("nested sample fails once not-condition breaks", evaluator.evaluate(nested_cond), false)
	state.set_flag("gar_exposed", false)

	_check("dictionary with multiple keys requires all", evaluator.evaluate({"flag": "met_kapitan_gar", "trust_gte": 10}), true)
	_check("array condition requires all entries", evaluator.evaluate([{"flag": "met_kapitan_gar"}, {"trust_gte": 100}]), false)

	# check + fail_forward: force success (difficulty far below score) and
	# failure (difficulty far above score) via the seeded roll.
	var success_check: Dictionary = {
		"id": "demo_success",
		"skill": "bureaucracy", "stat": "diskarte", "difficulty": -100,
		"success": [{"add_clue": "demo_success_clue"}],
		"fail_forward": [{"add_clue": "demo_fail_clue"}],
	}
	_check("check succeeds when difficulty is trivial", evaluator.evaluate({"check": success_check}), true)
	_check("check success ran its success effect", state.clues.has("demo_success_clue"), true)

	var fail_check: Dictionary = {
		"id": "demo_fail",
		"skill": "bureaucracy", "stat": "diskarte", "difficulty": 100,
		"success": [{"add_clue": "should_not_appear"}],
		"fail_forward": [{"add_clue": "demo_fail_forward_clue"}],
	}
	_check("check fails when difficulty is extreme", evaluator.evaluate({"check": fail_check}), false)
	_check("check failure ran its fail_forward effect", state.clues.has("demo_fail_forward_clue"), true)

	# Effects: live keys.
	effect_runner.run_one({"set_flag": "store_saved_from_demolition"})
	_check("effect set_flag applied", state.has_flag("store_saved_from_demolition"), true)
	effect_runner.run_one({"add_trust": 5})
	_check("effect add_trust applied (trust now 15)", state.trust, 15)
	effect_runner.run_one({"faction_delta": {"id": "residents", "amount": 10}})
	_check("effect faction_delta applied (residents now 40)", state.get_faction("residents"), 40)
	effect_runner.run_one({"give_item": {"id": "stamped_clearance", "qty": 2}})
	_check("effect give_item applied (now 3)", state.item_count("stamped_clearance"), 3)

	# quest condition / start_quest / set_quest_state: now live (Step 13).
	_check("quest condition defaults to locked", evaluator.evaluate({"quest": {"id": "demo_quest", "state": "locked"}}), true)
	effect_runner.run_one({"start_quest": "demo_quest"})
	_check("quest condition is active after start_quest", evaluator.evaluate({"quest": {"id": "demo_quest", "state": "active"}}), true)
	effect_runner.run_one({"set_quest_state": {"id": "demo_quest", "state": "done"}})
	_check("quest condition is done after set_quest_state", evaluator.evaluate({"quest": {"id": "demo_quest", "state": "done"}}), true)

	# Effects: a stub key never errors and still reports itself.
	effect_runner.run_one({"add_pesos": 120})
	print("[demo] stub effect add_pesos ran without error (no system yet)")

	print("[demo] condition/effect demo complete")

## Compares actual to expected and prints PASS/FAIL with the label.
func _check(label: String, actual: Variant, expected: Variant) -> void:
	if actual == expected:
		print("PASS: %s" % label)
	else:
		print("FAIL: %s (expected %s, got %s)" % [label, expected, actual])
