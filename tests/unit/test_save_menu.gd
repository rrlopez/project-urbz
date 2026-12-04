extends GutTest

var _menu: SaveMenu

func before_each() -> void:
	_menu = load("res://scenes/ui/save_menu.tscn").instantiate()
	add_child_autofree(_menu)

func test_opening_focuses_first_slot_save_button() -> void:
	_menu.open()
	assert_true(_menu.visible)
	var first_row: HBoxContainer = _menu.get_node("Panel/VBoxContainer").get_child(0) as HBoxContainer
	assert_true((first_row.get_node("SaveButton") as Button).has_focus())

func test_cancel_closes_menu() -> void:
	_menu.open()
	assert_true(_menu.visible)
	var event: InputEventAction = InputEventAction.new()
	event.action = "cancel"
	event.pressed = true
	_menu._unhandled_input(event)
	assert_false(_menu.visible)

func test_pause_does_not_open_menu() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "pause"
	event.pressed = true
	_menu._unhandled_input(event)
	assert_false(_menu.visible)

func test_every_slot_button_and_close_button_are_focus_all() -> void:
	for row in _menu.get_node("Panel/VBoxContainer").get_children():
		assert_eq((row.get_node("SaveButton") as Button).focus_mode, Control.FOCUS_ALL)
		assert_eq((row.get_node("LoadButton") as Button).focus_mode, Control.FOCUS_ALL)
	assert_eq(_menu.get_node("Panel/CloseButton").focus_mode, Control.FOCUS_ALL)

func test_builds_one_row_per_manual_slot() -> void:
	var expected: int = get_node("/root/SaveManager").slot_count()
	assert_eq(_menu.get_node("Panel/VBoxContainer").get_child_count(), expected)
