extends GutTest

const THRESHOLD: float = 0.2

func test_key_event_classifies_as_keyboard_mouse() -> void:
	var event := InputEventKey.new()
	var result: int = InputDeviceAutoload.classify_event(event, THRESHOLD)
	assert_eq(result, InputDeviceAutoload.Device.KEYBOARD_MOUSE)

func test_mouse_button_event_classifies_as_keyboard_mouse() -> void:
	var event := InputEventMouseButton.new()
	var result: int = InputDeviceAutoload.classify_event(event, THRESHOLD)
	assert_eq(result, InputDeviceAutoload.Device.KEYBOARD_MOUSE)

func test_joypad_button_event_classifies_as_controller() -> void:
	var event := InputEventJoypadButton.new()
	var result: int = InputDeviceAutoload.classify_event(event, THRESHOLD)
	assert_eq(result, InputDeviceAutoload.Device.CONTROLLER)

func test_joypad_motion_above_threshold_classifies_as_controller() -> void:
	var event := InputEventJoypadMotion.new()
	event.axis_value = 0.5
	var result: int = InputDeviceAutoload.classify_event(event, THRESHOLD)
	assert_eq(result, InputDeviceAutoload.Device.CONTROLLER)

func test_joypad_motion_below_threshold_is_ignored() -> void:
	var event := InputEventJoypadMotion.new()
	event.axis_value = 0.05
	var result: int = InputDeviceAutoload.classify_event(event, THRESHOLD)
	assert_eq(result, -1)

func test_set_device_emits_signal_only_on_change() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	var input_device: Node = get_node("/root/InputDevice")
	input_device.current_device = InputDeviceAutoload.Device.KEYBOARD_MOUSE
	watch_signals(event_bus)

	input_device.set_device(InputDeviceAutoload.Device.KEYBOARD_MOUSE)
	assert_signal_not_emitted(event_bus, "input_device_changed")

	input_device.set_device(InputDeviceAutoload.Device.CONTROLLER)
	assert_signal_emitted(event_bus, "input_device_changed")
	assert_eq(input_device.current_device, InputDeviceAutoload.Device.CONTROLLER)
