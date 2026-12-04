extends GutTest
## KuwadernoPanel: notebook toggle, cancel-closes, GameClock pause lock
## (Decision 2), not opening while a dialogue is open, tab switching via
## tab_previous/tab_next, and rebuilding rows from GameState (step-11 plan
## tasks 7-8).

var _panel: KuwadernoPanel
var _clock: Node
var _dialogue_runner: Node

func before_each() -> void:
	get_node("/root/GameState").reset()
	get_node("/root/GameState").set_flag("kuwaderno_found")  # Step 20: panel is gated until the intro finds it
	_clock = get_node("/root/GameClock")
	_dialogue_runner = get_node("/root/DialogueRunner")
	_panel = load("res://scenes/ui/kuwaderno.tscn").instantiate()
	add_child_autofree(_panel)

func after_each() -> void:
	if bool(_dialogue_runner.get("is_open")):
		_dialogue_runner.end()
	get_node("/root/GameState").reset()

func _press(action: String) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event

func test_hidden_by_default() -> void:
	assert_false(_panel.visible)

func test_does_not_open_before_kuwaderno_found_flag_is_set() -> void:
	get_node("/root/GameState").flags.erase("kuwaderno_found")
	_panel._unhandled_input(_press("notebook"))
	assert_false(_panel.visible)

func test_notebook_opens_and_closes() -> void:
	_panel._unhandled_input(_press("notebook"))
	assert_true(_panel.visible)
	_panel._unhandled_input(_press("notebook"))
	assert_false(_panel.visible)

func test_cancel_closes_while_open() -> void:
	_panel._unhandled_input(_press("notebook"))
	assert_true(_panel.visible)
	_panel._unhandled_input(_press("cancel"))
	assert_false(_panel.visible)

func test_opening_pauses_clock_and_closing_restores_prior_state() -> void:
	_clock.set("paused", false)
	_panel._unhandled_input(_press("notebook"))
	assert_true(bool(_clock.get("paused")))
	_panel._unhandled_input(_press("notebook"))
	assert_false(bool(_clock.get("paused")))

func test_does_not_open_while_dialogue_is_open() -> void:
	get_node("/root/DataRegistry").load_all()
	_dialogue_runner.start("lola_pacing_intro")
	_panel._unhandled_input(_press("notebook"))
	assert_false(_panel.visible)
	_dialogue_runner.end()

func test_tab_next_and_previous_wrap_around() -> void:
	_panel._unhandled_input(_press("notebook"))
	var tabs: TabContainer = _panel.get_node("Panel/TabContainer")
	assert_eq(tabs.current_tab, 0)
	_panel._unhandled_input(_press("tab_next"))
	assert_eq(tabs.current_tab, 1)
	_panel._unhandled_input(_press("tab_previous"))
	assert_eq(tabs.current_tab, 0)
	_panel._unhandled_input(_press("tab_previous"))
	assert_eq(tabs.current_tab, tabs.get_tab_count() - 1)

func test_debts_tab_shows_added_debt() -> void:
	get_node("/root/GameState").add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	var box: VBoxContainer = _panel.get_node("Panel/TabContainer/DebtsTab/VBox")
	assert_eq(box.get_child_count(), 1)

func test_clues_tab_shows_added_clue_as_a_card() -> void:
	get_node("/root/GameState").add_clue("name_on_list")
	var board: ClueBoard = _panel.get_node("Panel/TabContainer/CluesTab/ClueBoard")
	assert_eq(board.get_child_count(), 1)

func test_people_tab_lists_debt_npc_and_five_factions() -> void:
	get_node("/root/GameState").add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	var box: VBoxContainer = _panel.get_node("Panel/TabContainer/PeopleTab/VBox")
	assert_eq(box.get_child_count(), 1 + GameStateAutoload.FACTION_IDS.size())

func test_quests_tab_empty_by_default() -> void:
	var box: VBoxContainer = _panel.get_node("Panel/TabContainer/QuestsTab/VBox")
	assert_eq(box.get_child_count(), 1)

func test_quests_tab_shows_active_quest_as_a_focusable_button() -> void:
	get_node("/root/DataRegistry").load_all()
	get_node("/root/QuestRunner").start_quest("clearance_longcut_clinic")
	var box: VBoxContainer = _panel.get_node("Panel/TabContainer/QuestsTab/VBox")
	assert_eq(box.get_child_count(), 1)
	var button: Button = box.get_child(0)
	assert_eq(button.focus_mode, Control.FOCUS_ALL)
