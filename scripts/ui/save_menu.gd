class_name SaveMenu
extends CanvasLayer
## Focus-navigable save/load menu: one row per manual save slot
## (SaveManager.slot_count(), separate from SaveManager.AUTOSAVE_SLOT) with
## Save/Load buttons, plus a Close button. Opens on "pause", closes on
## "cancel" or Close (consumed so it doesn't also toggle the debug panel).
## Pauses GameClock while open so the world doesn't keep advancing behind it.

@onready var _rows: VBoxContainer = $Panel/VBoxContainer
@onready var _close_button: Button = $Panel/CloseButton

## GameClock.paused value from right before this menu opened, restored on close.
var _was_clock_paused: bool = false

func _ready() -> void:
	visible = false
	_close_button.text = ObjectLoader.get_text("save.close_button")
	_build_rows()
	_close_button.pressed.connect(_close)

func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pause"):
		_open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("cancel"):
		_close()
		get_viewport().set_input_as_handled()

## Opens the menu, refreshes every slot's summary label, pauses the clock,
## and focuses the first row's Save button.
func _open() -> void:
	_refresh_labels()
	visible = true
	var clock: Node = get_node("/root/GameClock")
	_was_clock_paused = bool(clock.paused)
	clock.paused = true
	if _rows.get_child_count() > 0:
		var first_row: HBoxContainer = _rows.get_child(0) as HBoxContainer
		(first_row.get_node("SaveButton") as Button).grab_focus()

## Closes the menu and restores GameClock's pause state to what it was before opening.
func _close() -> void:
	visible = false
	get_node("/root/GameClock").paused = _was_clock_paused

## Builds one row per manual save slot (Label + Save + Load buttons) and
## chains their focus order, ending with the Close button.
func _build_rows() -> void:
	var slot_count: int = get_node("/root/SaveManager").slot_count()
	for slot in range(1, slot_count + 1):
		var row: HBoxContainer = HBoxContainer.new()
		row.name = "SlotRow%d" % slot
		var label: Label = Label.new()
		label.name = "SlotLabel"
		label.custom_minimum_size = Vector2(220.0, 0.0)
		row.add_child(label)
		var save_button: Button = Button.new()
		save_button.name = "SaveButton"
		save_button.focus_mode = Control.FOCUS_ALL
		save_button.text = ObjectLoader.get_text("save.save_button")
		save_button.pressed.connect(_on_save_pressed.bind(slot))
		row.add_child(save_button)
		var load_button: Button = Button.new()
		load_button.name = "LoadButton"
		load_button.focus_mode = Control.FOCUS_ALL
		load_button.text = ObjectLoader.get_text("save.load_button")
		load_button.pressed.connect(_on_load_pressed.bind(slot))
		row.add_child(load_button)
		_rows.add_child(row)
	_chain_focus()

## Chains Up/Down focus between every row's Save/Load button and the Close
## button in order, wrapping top-to-bottom (same pattern as debug_panel.gd).
func _chain_focus() -> void:
	var buttons: Array = []
	for row in _rows.get_children():
		buttons.append((row as HBoxContainer).get_node("SaveButton"))
		buttons.append((row as HBoxContainer).get_node("LoadButton"))
	buttons.append(_close_button)
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)

func _on_save_pressed(slot: int) -> void:
	get_node("/root/SaveManager").save_slot(slot)
	_refresh_labels()

func _on_load_pressed(slot: int) -> void:
	get_node("/root/SaveManager").load_slot(slot)
	_close()

## Rewrites every row's SlotLabel from SaveManager.slot_info (empty-slot
## wording if that slot has never been saved to).
func _refresh_labels() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	for i in range(_rows.get_child_count()):
		var slot: int = i + 1
		var row: HBoxContainer = _rows.get_child(i) as HBoxContainer
		var label: Label = row.get_node("SlotLabel") as Label
		var info: Dictionary = save_manager.slot_info(slot)
		if info.is_empty():
			label.text = ObjectLoader.get_text("save.empty_slot") % slot
		else:
			label.text = ObjectLoader.get_text("save.slot_info") % [slot, int(info.get("day", 0)), String(info.get("time", ""))]
