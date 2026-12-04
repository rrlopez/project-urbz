extends GutTest
## Covers IntroDirector (Step 20 plan task 6): game_started_new starts
## arrival_first_week + intro_arrival, and the arrival dialogue's reused
## Lola Pacing first-debt effects plus the new kuwaderno_found flag gate.

var _director: IntroDirector
var _dialogue_runner: Node
var _state: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_state.reset()
	_dialogue_runner = get_node("/root/DialogueRunner")
	_director = IntroDirector.new()
	add_child_autofree(_director)

func after_each() -> void:
	if bool(_dialogue_runner.get("is_open")):
		_dialogue_runner.end()
	_state.reset()

func test_game_started_new_starts_dialogue_and_quest() -> void:
	get_node("/root/EventBus").game_started_new.emit()
	assert_true(bool(_dialogue_runner.get("is_open")))
	assert_eq(_state.get_quest_state("arrival_first_week"), "active")

func test_offer_help_choice_adds_debt_and_kuwaderno_found_flag() -> void:
	get_node("/root/EventBus").game_started_new.emit()
	_dialogue_runner.continue_dialogue()  # arrival -> lola_greets
	_dialogue_runner.continue_dialogue()  # lola_greets -> kuwaderno_found
	_dialogue_runner.choose(0)  # "offer help" choice
	assert_true(_state.has_flag("met_lola_pacing"))
	assert_true(_state.has_flag("kuwaderno_found"))
	assert_eq(_state.debt_total("owed_to_player", "lola_pacing"), _state.debt_value("small"))

func test_leave_choice_still_sets_kuwaderno_found_flag() -> void:
	get_node("/root/EventBus").game_started_new.emit()
	_dialogue_runner.continue_dialogue()
	_dialogue_runner.continue_dialogue()
	_dialogue_runner.choose(1)  # "leave" choice
	assert_true(_state.has_flag("kuwaderno_found"))
	assert_false(_state.has_flag("met_lola_pacing"))

func test_kuwaderno_stays_locked_before_flag_is_set() -> void:
	var kuwaderno: Node = load("res://scenes/ui/kuwaderno.tscn").instantiate()
	add_child_autofree(kuwaderno)
	var event: InputEventAction = InputEventAction.new()
	event.action = "notebook"
	event.pressed = true
	kuwaderno._unhandled_input(event)
	assert_false(kuwaderno.visible)
