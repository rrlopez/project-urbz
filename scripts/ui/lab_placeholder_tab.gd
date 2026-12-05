class_name LabPlaceholderTab
extends Control
## Placeholder tab shown for systems not yet implemented. Reads _step_number
## from scene metadata to show which step will fill it in.

@export var _step_number: int = 0

func _ready() -> void:
	var label: Label = Label.new()
	label.focus_mode = Control.FOCUS_ALL
	label.text = ObjectLoader.get_text("lab.not_implemented") + "\n" + \
		ObjectLoader.get_text("lab.not_implemented_step") % _step_number
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(label)
