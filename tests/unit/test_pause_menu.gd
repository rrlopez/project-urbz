extends GutTest
## Covers PauseMenu (Step 20 plan): owns `pause`, opens/closes SaveMenu, focus wrap.

var _menu: PauseMenu
var _save_menu: SaveMenu

func before_each() -> void:
	_save_menu = load("res://scenes/ui/save_menu.tscn").instantiate()
	add_child_autofree(_save_menu)
	_menu = load("res://scenes/ui/pause_menu.tscn").instantiate()
	add_child_autofree(_menu)
	_menu.save_menu_path = _menu.get_path_to(_save_menu)

func test_hidden_by_default() -> void:
	assert_false(_menu.visible)

func test_pause_action_opens_menu_and_focuses_resume() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "pause"
	event.pressed = true
	_menu._unhandled_input(event)
	assert_true(_menu.visible)
	assert_true(_menu.get_node("Panel/VBox/ResumeButton").has_focus())

func test_cancel_closes_menu() -> void:
	_menu._open()
	var event: InputEventAction = InputEventAction.new()
	event.action = "cancel"
	event.pressed = true
	_menu._unhandled_input(event)
	assert_false(_menu.visible)

func test_save_load_button_opens_save_menu_and_hides_pause_menu() -> void:
	_menu._open()
	_menu._on_save_load_pressed()
	assert_false(_menu.visible)
	assert_true(_save_menu.visible)

func test_resume_restores_clock_pause_state() -> void:
	var clock: Node = get_node("/root/GameClock")
	clock.paused = false
	_menu._open()
	assert_true(clock.paused)
	_menu.close()
	assert_false(clock.paused)

func test_focus_wraps_from_last_to_first_button() -> void:
	var buttons: Array = [
		_menu.get_node("Panel/VBox/ResumeButton"),
		_menu.get_node("Panel/VBox/SaveLoadButton"),
		_menu.get_node("Panel/VBox/MainMenuButton"),
		_menu.get_node("Panel/VBox/QuitButton"),
	]
	var last: Button = buttons[3]
	var first: Button = buttons[0]
	assert_eq(last.get_node(last.focus_neighbor_bottom), first)
	assert_eq(first.get_node(first.focus_neighbor_top), last)
