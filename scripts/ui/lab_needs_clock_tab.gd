class_name LabNeedsClockTab
extends Control
## Needs/Clock tab for the Mechanics Lab. Dynamically builds one SpinBox row per
## need id from Needs.need_ids(), plus clock-jump buttons reusing GameClock's API.

var _spinboxes: Dictionary = {}

func _ready() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vbox)
	_build_need_rows(vbox)
	_build_clock_buttons(vbox)

## Adds one HBox (Label + SpinBox + Set Button) per need id.
func _build_need_rows(parent: VBoxContainer) -> void:
	var needs: Node = get_node("/root/Needs")
	for need_id in needs.need_ids():
		var hbox: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = ObjectLoader.get_text("lab.needs.need_label") % need_id
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var spinbox: SpinBox = SpinBox.new()
		spinbox.min_value = 0.0
		spinbox.max_value = 100.0
		spinbox.step = 1.0
		spinbox.value = needs.get_value(need_id)
		spinbox.focus_mode = Control.FOCUS_ALL
		_spinboxes[need_id] = spinbox
		var set_btn: Button = Button.new()
		set_btn.text = ObjectLoader.get_text("lab.needs.set_button")
		set_btn.focus_mode = Control.FOCUS_ALL
		set_btn.pressed.connect(_on_set_need.bind(need_id))
		hbox.add_child(label)
		hbox.add_child(spinbox)
		hbox.add_child(set_btn)
		parent.add_child(hbox)

## Adds clock-jump and force-day-type buttons.
func _build_clock_buttons(parent: VBoxContainer) -> void:
	var actions: Array[Dictionary] = [
		{"key": "lab.clock.jump_hour",    "cb": _on_jump_hour},
		{"key": "lab.clock.jump_day",     "cb": _on_jump_day},
		{"key": "lab.clock.force_weekday","cb": _on_force_weekday},
		{"key": "lab.clock.force_weekend","cb": _on_force_weekend},
		{"key": "lab.clock.force_payday", "cb": _on_force_payday},
		{"key": "lab.clock.clear_force",  "cb": _on_clear_force},
	]
	for action in actions:
		var btn: Button = Button.new()
		btn.text = ObjectLoader.get_text(String(action["key"]))
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(action["cb"] as Callable)
		parent.add_child(btn)

func _on_set_need(need_id: String) -> void:
	var spinbox: SpinBox = _spinboxes[need_id] as SpinBox
	get_node("/root/Needs").set_values({need_id: spinbox.value})

func _on_jump_hour() -> void:
	get_node("/root/GameClock").jump_hours(1)

func _on_jump_day() -> void:
	get_node("/root/GameClock").jump_days(1)

func _on_force_weekday() -> void:
	get_node("/root/GameClock").force_day_type("weekday")

func _on_force_weekend() -> void:
	get_node("/root/GameClock").force_day_type("weekend")

func _on_force_payday() -> void:
	get_node("/root/GameClock").force_day_type("payday")

func _on_clear_force() -> void:
	get_node("/root/GameClock").force_day_type("")
