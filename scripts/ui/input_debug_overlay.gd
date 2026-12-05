class_name InputDebugOverlay
extends CanvasLayer
## Dev-only overlay (only instantiated when OS.is_debug_build() is true) showing the
## last-used input device and the currently-active InputMap actions. Toggled by
## the debug_toggle action. Reads EventBus/InputDevice by node path, no direct refs.

@onready var _label: Label = $Label

var _device_names: Dictionary = {0: "Keyboard/Mouse", 1: "Controller"}

func _ready() -> void:
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.10, 0.90)
	bg.offset_left = 12.0
	bg.offset_top = 12.0
	bg.offset_right = 424.0
	bg.offset_bottom = 224.0
	add_child(bg)
	move_child(bg, 0)
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.input_device_changed.connect(_on_input_device_changed)
	_refresh_label()

func _process(_delta: float) -> void:
	if visible:
		_refresh_label()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		visible = not visible

## Handler for EventBus.input_device_changed; refreshes the label immediately.
func _on_input_device_changed(_device: int) -> void:
	_refresh_label()

## Rebuilds the overlay text from the current input device and pressed actions.
func _refresh_label() -> void:
	var input_device: Node = get_node("/root/InputDevice")
	var device: int = input_device.current_device
	var lines: PackedStringArray = []
	lines.append("Device: %s" % _device_names.get(device, "Unknown"))
	lines.append("Active actions:")
	for action in InputMap.get_actions():
		var action_name: String = String(action)
		if action_name.begins_with("ui_"):
			continue
		if Input.is_action_pressed(action_name):
			lines.append("  " + action_name)
	_label.text = "\n".join(lines)
