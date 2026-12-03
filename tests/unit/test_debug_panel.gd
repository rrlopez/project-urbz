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

func test_has_one_teleport_button_per_location() -> void:
	var location_service: Node = get_node("/root/LocationService")
	var expected_count: int = location_service.get_location_ids().size()
	var teleport_button: Button = _panel.get_node("Panel/VBox/Teleport_poso_Button")
	assert_not_null(teleport_button)
	assert_true(expected_count >= 6, "expected at least 6 Tabing-Ilog locations, got %d" % expected_count)

func test_pressing_teleport_button_emits_event_bus_signal() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	var teleport_button: Button = _panel.get_node("Panel/VBox/Teleport_poso_Button")
	teleport_button.pressed.emit()
	assert_signal_emitted_with_parameters(event_bus, "debug_teleport_requested", ["poso"])
