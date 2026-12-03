class_name InteractPrompt
extends Label3D
## Billboard "[E] Fridge" style prompt shown above the currently detected
## interactable. Listens to EventBus.interact_target_changed and input_device_changed.

const HEIGHT_OFFSET: Vector3 = Vector3(0, 1.4, 0)

var _target: Node = null
var _device: int = 0

func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	visible = false
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.interact_target_changed.connect(_on_target_changed)
	event_bus.input_device_changed.connect(_on_device_changed)

func _process(_delta: float) -> void:
	if _target != null and is_instance_valid(_target):
		global_position = (_target as Node3D).global_position + HEIGHT_OFFSET

## Handler for EventBus.interact_target_changed; shows/hides and rebuilds the label.
func _on_target_changed(target: Node) -> void:
	_target = target
	visible = target != null
	if target != null:
		_refresh_text()

## Handler for EventBus.input_device_changed; rebuilds the glyph for the new device.
func _on_device_changed(device: int) -> void:
	_device = device
	if _target != null:
		_refresh_text()

## Rebuilds the "[glyph] label" text from the current target's actions, or
## "[glyph] Talk to <name>" for an NPC's TalkArea (group "interactable_npc").
func _refresh_text() -> void:
	var glyph: String = InputGlyphs.glyph_for("interact", _device)
	if _target.is_in_group("interactable_npc"):
		var npc_name: String = String(_target.call("get_display_name"))
		text = "[%s] %s %s" % [glyph, ObjectLoader.get_text("ui.dialogue.talk_to"), npc_name]
		return
	if not (_target is Interactable):
		return
	var interactable: Interactable = _target as Interactable
	var actions: Array = interactable.get_actions()
	var label: String = interactable.get_display_name()
	if actions.size() == 1:
		label = ObjectLoader.get_text(String(actions[0].get("label_key", label)))
	text = "[%s] %s" % [glyph, label]
