class_name TutorialPrompt
extends CanvasLayer
## HUD-corner tutorial prompt (Step 20 plan): shows the current tutorial
## step's text plus an InputGlyphs glyph for its `glyph_action` (if any).
## Driven entirely by TutorialDirector calling show_step()/hide(); has no
## logic of its own beyond rebuilding its glyph on input-device changes.

@onready var _label: Label = $Panel/Label

var _glyph_action: String = ""
var _raw_text: String = ""

func _ready() -> void:
	visible = false
	get_node("/root/EventBus").input_device_changed.connect(_on_device_changed)

## Shows text with glyph_action's glyph prefixed (if glyph_action is non-empty).
func show_step(text: String, glyph_action: String) -> void:
	_glyph_action = glyph_action
	_raw_text = text
	visible = true
	_refresh_text()

func hide_step() -> void:
	visible = false

func _on_device_changed(_device: int) -> void:
	if visible:
		_refresh_text()

## Rebuilds the label text with the current device's glyph prefixed.
func _refresh_text() -> void:
	if _glyph_action.is_empty():
		_label.text = _raw_text
		return
	var device: int = int(get_node("/root/InputDevice").current_device)
	var glyph: String = InputGlyphs.glyph_for(_glyph_action, device)
	_label.text = "[%s] %s" % [glyph, _raw_text]
