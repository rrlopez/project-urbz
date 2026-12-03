extends GutTest

var _panel: DebugPanel

func before_each() -> void:
	_panel = load("res://scenes/ui/debug_panel.tscn").instantiate()
	add_child_autofree(_panel)

func test_hidden_by_default() -> void:
	assert_false(_panel.visible)

func test_toggle_action_shows_panel() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	assert_true(_panel.visible)

func test_toggle_action_focuses_first_button() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	var first_button: Button = _panel.get_node("Panel/VBox/JumpHourButton") as Button
	assert_true(first_button.has_focus())

func test_toggle_twice_hides_panel_again() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	_panel._unhandled_input(event)
	assert_false(_panel.visible)
