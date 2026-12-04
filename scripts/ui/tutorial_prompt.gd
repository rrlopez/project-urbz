class_name TutorialPrompt
extends CanvasLayer
## HUD-corner tutorial prompt (Step 20 plan): shows the current tutorial
## step's text plus an InputGlyphs glyph for its `glyph_action` (if any).
## Driven mainly by TutorialDirector calling show_step()/hide_step(); also
## hides itself (without losing the current step) while a dialogue, the
## Kuwaderno or a menu is open (Step 21 readability pass), via EventBus
## dialogue_started/ended, kuwaderno_opened/closed and menu_opened/closed.

@onready var _label: Label = $Panel/Label

var _glyph_action: String = ""
var _raw_text: String = ""
## True while TutorialDirector wants a step shown (independent of _blocking_count).
var _has_step: bool = false
## Count of currently-open blocking UIs (dialogue/Kuwaderno/menu); hidden while > 0.
var _blocking_count: int = 0

func _ready() -> void:
	visible = false
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.input_device_changed.connect(_on_device_changed)
	event_bus.dialogue_started.connect(_on_blocking_opened)
	event_bus.dialogue_ended.connect(_on_blocking_closed)
	event_bus.kuwaderno_opened.connect(_on_blocking_opened_no_args)
	event_bus.kuwaderno_closed.connect(_on_blocking_closed_no_args)
	event_bus.menu_opened.connect(_on_blocking_opened_no_args)
	event_bus.menu_closed.connect(_on_blocking_closed_no_args)

## Shows text with glyph_action's glyph prefixed (if glyph_action is non-empty).
func show_step(text: String, glyph_action: String) -> void:
	_glyph_action = glyph_action
	_raw_text = text
	_has_step = true
	_refresh_text()
	_update_visibility()

func hide_step() -> void:
	_has_step = false
	_update_visibility()

func _on_device_changed(_device: int) -> void:
	if visible:
		_refresh_text()

func _on_blocking_opened(_a: Variant) -> void:
	_on_blocking_opened_no_args()

func _on_blocking_closed(_a: Variant) -> void:
	_on_blocking_closed_no_args()

func _on_blocking_opened_no_args() -> void:
	_blocking_count += 1
	_update_visibility()

func _on_blocking_closed_no_args() -> void:
	_blocking_count = max(_blocking_count - 1, 0)
	_update_visibility()

func _update_visibility() -> void:
	visible = _has_step and _blocking_count <= 0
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
