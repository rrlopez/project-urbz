class_name InputDeviceAutoload
extends Node
## Autoload. Tracks the last-used input device (keyboard/mouse vs controller) for UI glyph swapping.

enum Device { KEYBOARD_MOUSE, CONTROLLER }

## Joypad axis motion below this magnitude does not count as controller use (stick drift).
const JOY_MOTION_THRESHOLD: float = 0.2

var current_device: int = Device.KEYBOARD_MOUSE

func _input(event: InputEvent) -> void:
	var classified: int = classify_event(event, JOY_MOTION_THRESHOLD)
	if classified == -1:
		return
	set_device(classified)

## Pure classification: returns Device.KEYBOARD_MOUSE, Device.CONTROLLER, or -1 if the
## event does not indicate device use (e.g. joypad motion under the threshold).
static func classify_event(event: InputEvent, joy_motion_threshold: float) -> int:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		return Device.KEYBOARD_MOUSE
	if event is InputEventJoypadButton:
		return Device.CONTROLLER
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if absf(motion.axis_value) >= joy_motion_threshold:
			return Device.CONTROLLER
		return -1
	return -1

## Updates current_device and emits EventBus.input_device_changed only when it changes.
func set_device(device: int) -> void:
	if device == current_device:
		return
	current_device = device
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.input_device_changed.emit(current_device)
