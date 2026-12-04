extends GutTest
## QuestRunner: locked -> available -> active -> done/failed transitions,
## objective-by-objective advancement, timers (incl. failing via timer
## expiry), unlocks and web completion (step-13 plan task 4).

var _state: Node
var _runner: Node
var _event_bus: Node
var _clock: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_runner = get_node("/root/QuestRunner")
	_event_bus = get_node("/root/EventBus")
	_clock = get_node("/root/GameClock")
	_state.reset()
	_clock.total_minutes = 0

func after_each() -> void:
	var dialogue_runner: Node = get_node("/root/DialogueRunner")
	if bool(dialogue_runner.get("is_open")):
		dialogue_runner.end()
	_state.reset()

func test_sidedoor_node_locked_until_requires_met() -> void:
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "locked")
	_state.set_flag("met_jun_jun_pacheco")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "available")

func test_longcut_node_available_immediately_no_requirement() -> void:
	_runner.recheck_all()
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "available")

func test_sidedoor_route_completes_end_to_end() -> void:
	_state.set_flag("met_jun_jun_pacheco")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "available")
	_event_bus.location_entered.emit("stamp_clerk_stall")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "active")
	_event_bus.npc_talk_requested.emit("clerk_ningning")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "done")
	assert_true(_state.item_count("stamped_clearance") >= 1)
	assert_true(_state.clues.has("stamp_source"))
	assert_true(_state.has_flag("knows_clerk_name"))
	assert_eq(_state.debt_total("owed_by_player", "clerk_ningning"), _state.debt_value("small"))

func test_shortcut_route_completes_end_to_end() -> void:
	_state.set_flag("met_kapitan_gar")
	_state.add_influence(1)
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "available")
	_event_bus.location_entered.emit("matibag_office_branch")
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "active")
	_event_bus.quest_choice_made.emit("accept_stamp")
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "done")
	assert_true(_state.clues.has("name_on_list"))
	assert_true(_state.has_flag("being_followed"))
	assert_eq(_state.debt_total("owed_by_player", "rex_matibag"), _state.debt_value("medium"))

func test_longcut_route_completes_end_to_end_with_wait_until() -> void:
	_runner.recheck_all()
	_event_bus.action_finished.emit("clinic_supply_cabinet", "restock_supplies")
	_event_bus.action_finished.emit("clinic_waiting_chairs", "arrange_chairs")
	_event_bus.npc_talk_requested.emit("sol_camacho")
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "active")
	_clock.jump_days(1)
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "done")
	assert_true(_state.clues.has("ledger_mismatch"))
	assert_true(_state.has_memory("sol_camacho", "helped_clinic"))

func test_each_route_gives_distinct_clue_and_all_grant_stamped_clearance() -> void:
	_state.set_flag("met_jun_jun_pacheco")
	_event_bus.location_entered.emit("stamp_clerk_stall")
	_event_bus.npc_talk_requested.emit("clerk_ningning")
	assert_true(_state.clues.has("stamp_source"))
	assert_false(_state.clues.has("name_on_list"))
	assert_false(_state.clues.has("ledger_mismatch"))
	assert_eq(_state.item_count("stamped_clearance"), 1)

func test_node_fails_when_timer_expires_before_completion() -> void:
	_state.set_flag("met_kapitan_gar")
	_state.add_influence(1)
	_event_bus.location_entered.emit("matibag_office_branch")
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "active")
	_clock.jump_days(3)
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "failed")
	assert_true(_state.has_flag("tail_caught_up"))

func test_timer_does_not_fail_a_node_already_done() -> void:
	_state.set_flag("met_kapitan_gar")
	_state.add_influence(1)
	_event_bus.location_entered.emit("matibag_office_branch")
	_event_bus.quest_choice_made.emit("accept_stamp")
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "done")
	_clock.jump_days(3)
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "done")

func test_web_completes_once_min_nodes_to_clear_is_reached_and_locks_siblings() -> void:
	_runner.recheck_all()
	_state.set_flag("met_jun_jun_pacheco")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "available")
	_event_bus.action_finished.emit("clinic_supply_cabinet", "restock_supplies")
	_event_bus.action_finished.emit("clinic_waiting_chairs", "arrange_chairs")
	_event_bus.npc_talk_requested.emit("sol_camacho")
	_clock.jump_days(1)
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "done")
	assert_eq(_state.get_quest_state("web_act1_clearance"), "done")
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "locked")

func test_start_quest_starts_declared_timers() -> void:
	_runner.start_quest("clearance_shortcut_matibag")
	var timers: Array = _state.quest_timers
	assert_eq(timers.size(), 1)
	assert_eq(String(timers[0].quest_id), "clearance_shortcut_matibag")
	assert_eq(String(timers[0].timer_id), "being_followed_timer")

func test_process_unlocks_promotes_known_locked_target_to_available() -> void:
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "locked")
	_runner._process_unlocks({"unlocks": ["clearance_longcut_clinic"]})
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "available")

func test_process_unlocks_ignores_unknown_target_silently() -> void:
	_runner._process_unlocks({"unlocks": ["totally_unknown_quest_id"]})
	assert_eq(_state.get_quest_state("totally_unknown_quest_id"), "locked")
