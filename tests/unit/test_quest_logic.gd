extends GutTest
## QuestLogic: objective_met per objective type, next_state transitions,
## timer_expired edge cases, web_route_warnings (step-13 plan task 2).

func test_objective_met_go_to() -> void:
	var obj: Dictionary = {"type": "go_to", "location": "matibag_office_branch"}
	assert_true(QuestLogic.objective_met(obj, {"type": "go_to", "location": "matibag_office_branch"}))
	assert_false(QuestLogic.objective_met(obj, {"type": "go_to", "location": "poso"}))

func test_objective_met_talk_to() -> void:
	var obj: Dictionary = {"type": "talk_to", "npc": "sol_camacho"}
	assert_true(QuestLogic.objective_met(obj, {"type": "talk_to", "npc": "sol_camacho"}))
	assert_false(QuestLogic.objective_met(obj, {"type": "talk_to", "npc": "jun_jun_pacheco"}))

func test_objective_met_use_object_requires_matching_object_and_action() -> void:
	var obj: Dictionary = {"type": "use_object", "object_id": "clinic_supply_cabinet", "action_id": "restock_supplies"}
	assert_true(QuestLogic.objective_met(obj, {"type": "use_object", "object_id": "clinic_supply_cabinet", "action_id": "restock_supplies"}))
	assert_false(QuestLogic.objective_met(obj, {"type": "use_object", "object_id": "clinic_supply_cabinet", "action_id": "other"}))
	assert_false(QuestLogic.objective_met(obj, {"type": "use_object", "object_id": "other_object", "action_id": "restock_supplies"}))

func test_objective_met_use_object_without_action_id_matches_any_action() -> void:
	var obj: Dictionary = {"type": "use_object", "object_id": "clinic_supply_cabinet"}
	assert_true(QuestLogic.objective_met(obj, {"type": "use_object", "object_id": "clinic_supply_cabinet", "action_id": "whatever"}))

func test_objective_met_choice() -> void:
	var obj: Dictionary = {"type": "choice", "options": ["accept_stamp", "walk_away"]}
	assert_true(QuestLogic.objective_met(obj, {"type": "choice", "choice_id": "accept_stamp"}))
	assert_true(QuestLogic.objective_met(obj, {"type": "choice", "choice_id": "walk_away"}))
	assert_false(QuestLogic.objective_met(obj, {"type": "choice", "choice_id": "something_else"}))

func test_objective_met_have_item_default_qty_one() -> void:
	var obj: Dictionary = {"type": "have_item", "item": "pandesal_bag"}
	assert_false(QuestLogic.objective_met(obj, {"type": "have_item", "count": 0}))
	assert_true(QuestLogic.objective_met(obj, {"type": "have_item", "count": 1}))

func test_objective_met_have_item_respects_qty() -> void:
	var obj: Dictionary = {"type": "have_item", "item": "pandesal_bag", "qty": 3}
	assert_false(QuestLogic.objective_met(obj, {"type": "have_item", "count": 2}))
	assert_true(QuestLogic.objective_met(obj, {"type": "have_item", "count": 3}))

func test_objective_met_wait_until() -> void:
	var obj: Dictionary = {"type": "wait_until", "days": 1}
	assert_false(QuestLogic.objective_met(obj, {"type": "wait_until", "day": 5, "start_day": 5}))
	assert_true(QuestLogic.objective_met(obj, {"type": "wait_until", "day": 6, "start_day": 5}))

func test_objective_met_type_mismatch_is_false() -> void:
	var obj: Dictionary = {"type": "go_to", "location": "poso"}
	assert_false(QuestLogic.objective_met(obj, {"type": "talk_to", "npc": "poso"}))

func test_next_state_requires_met() -> void:
	assert_eq(QuestLogic.next_state("locked", "requires_met"), "available")
	assert_eq(QuestLogic.next_state("active", "requires_met"), "active")

func test_next_state_activate() -> void:
	assert_eq(QuestLogic.next_state("locked", "activate"), "active")
	assert_eq(QuestLogic.next_state("available", "activate"), "active")
	assert_eq(QuestLogic.next_state("done", "activate"), "done")

func test_next_state_complete() -> void:
	assert_eq(QuestLogic.next_state("active", "complete"), "done")
	assert_eq(QuestLogic.next_state("locked", "complete"), "locked")

func test_next_state_fail() -> void:
	assert_eq(QuestLogic.next_state("active", "fail"), "failed")
	assert_eq(QuestLogic.next_state("done", "fail"), "done")

func test_timer_expired_day_n_minus_1_vs_day_n() -> void:
	var timer: Dictionary = {"id": "t", "days": 2}
	assert_false(QuestLogic.timer_expired(timer, 5, 6))
	assert_true(QuestLogic.timer_expired(timer, 5, 7))

func test_web_route_warnings_passes_with_two_distinct_skill_stat_routes_and_one_no_requirement() -> void:
	var web: Dictionary = {"id": "w", "goal": "g"}
	var nodes: Array = [
		{"requires": {"skill_gte": {"skill": "cooking", "value": 2}}},
		{"requires": {}},
		{"requires": {"stat_gte": {"stat": "sipag", "value": 3}}},
	]
	assert_eq(QuestLogic.web_route_warnings(web, nodes).size(), 0)

func test_web_route_warnings_flags_fewer_than_two_distinct_skill_stat_routes() -> void:
	var web: Dictionary = {"id": "w", "goal": "g"}
	var nodes: Array = [
		{"requires": {"skill_gte": {"skill": "cooking", "value": 2}}},
		{"requires": {}},
	]
	var warnings: PackedStringArray = QuestLogic.web_route_warnings(web, nodes)
	assert_eq(warnings.size(), 1)
	assert_true(warnings[0].find("skill/stat") >= 0)

func test_web_route_warnings_flags_missing_no_requirement_route() -> void:
	var web: Dictionary = {"id": "w", "goal": "g"}
	var nodes: Array = [
		{"requires": {"skill_gte": {"skill": "cooking", "value": 2}}},
		{"requires": {"stat_gte": {"stat": "sipag", "value": 3}}},
	]
	var warnings: PackedStringArray = QuestLogic.web_route_warnings(web, nodes)
	assert_eq(warnings.size(), 1)
	assert_true(warnings[0].find("no skill/stat") >= 0)
