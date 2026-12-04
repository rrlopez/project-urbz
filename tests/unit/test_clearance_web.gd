extends GutTest
## web_act1_clearance: each of its three routes completes from fresh state,
## giving distinct clues/debts/flags, and all three grant stamped_clearance
## (quests-webs.md Required tests; step-13 plan task 6/Tests).

var _state: Node
var _runner: Node
var _event_bus: Node
var _dialogue_runner: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_runner = get_node("/root/QuestRunner")
	_event_bus = get_node("/root/EventBus")
	_dialogue_runner = get_node("/root/DialogueRunner")
	_state.reset()
	get_node("/root/GameClock").total_minutes = 0

func after_each() -> void:
	if bool(_dialogue_runner.get("is_open")):
		_dialogue_runner.end()
	_state.reset()

func _complete_shortcut() -> void:
	_state.set_flag("met_kapitan_gar")
	_state.add_influence(1)
	_event_bus.location_entered.emit("matibag_office_branch")
	_event_bus.quest_choice_made.emit("accept_stamp")

func _complete_longcut() -> void:
	_runner.recheck_all()
	_event_bus.action_finished.emit("clinic_supply_cabinet", "restock_supplies")
	_event_bus.action_finished.emit("clinic_waiting_chairs", "arrange_chairs")
	_event_bus.npc_talk_requested.emit("sol_camacho")
	get_node("/root/GameClock").jump_days(1)

func _complete_sidedoor() -> void:
	_state.set_flag("met_jun_jun_pacheco")
	_event_bus.location_entered.emit("stamp_clerk_stall")
	_event_bus.npc_talk_requested.emit("clerk_ningning")

func test_shortcut_route_grants_stamp_clue_and_debt() -> void:
	_complete_shortcut()
	assert_eq(_state.get_quest_state("clearance_shortcut_matibag"), "done")
	assert_eq(_state.item_count("stamped_clearance"), 1)
	assert_true(_state.clues.has("name_on_list"))
	assert_true(_state.has_flag("being_followed"))
	assert_eq(_state.debt_total("owed_by_player", "rex_matibag"), _state.debt_value("medium"))
	assert_false(_state.clues.has("ledger_mismatch"))
	assert_false(_state.clues.has("stamp_source"))

func test_longcut_route_grants_stamp_clue_and_memory() -> void:
	_complete_longcut()
	assert_eq(_state.get_quest_state("clearance_longcut_clinic"), "done")
	assert_eq(_state.item_count("stamped_clearance"), 1)
	assert_true(_state.clues.has("ledger_mismatch"))
	assert_true(_state.has_memory("sol_camacho", "helped_clinic"))
	assert_eq(_state.debt_total("owed_by_player", "rex_matibag"), 0)
	assert_false(_state.clues.has("name_on_list"))
	assert_false(_state.clues.has("stamp_source"))

func test_sidedoor_route_grants_stamp_clue_and_debt() -> void:
	_complete_sidedoor()
	assert_eq(_state.get_quest_state("clearance_sidedoor_stamps"), "done")
	assert_eq(_state.item_count("stamped_clearance"), 1)
	assert_true(_state.clues.has("stamp_source"))
	assert_true(_state.has_flag("knows_clerk_name"))
	assert_eq(_state.debt_total("owed_by_player", "clerk_ningning"), _state.debt_value("small"))
	assert_false(_state.clues.has("name_on_list"))
	assert_false(_state.clues.has("ledger_mismatch"))

func test_web_done_after_any_single_route() -> void:
	_complete_sidedoor()
	assert_eq(_state.get_quest_state("web_act1_clearance"), "done")
