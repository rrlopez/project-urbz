class_name SaveMenu
extends CanvasLayer
## Focus-navigable save/load menu: one row per manual save slot
## (SaveManager.slot_count(), separate from SaveManager.AUTOSAVE_SLOT) with
## Save/Load buttons, plus a Close button. Does NOT open itself on "pause"
## (Step 20: PauseMenu owns that action now and calls open() from its own
## Save/Load button); closes itself on "cancel" or Close (consumed so it
## doesn't also toggle the debug panel). Pauses GameClock while open so the
## world doesn't keep advancing behind it. When used from MainMenu (no live
## game to save/pause yet), set `in_game = false` before _ready() runs:
## Save buttons are hidden and Load emits `load_slot_requested(slot)` instead
## of calling SaveManager.load_slot directly (MainMenu needs to swap to the
## gameplay scene first, godot-api-notes.md 2026-12-04).

## False when this menu is reused from MainMenu rather than in a live game.
@export var in_game: bool = true

## Emitted instead of calling SaveManager.load_slot directly when `in_game`
## is false (MainMenu reads this to load after swapping to the gameplay scene).
signal load_slot_requested(slot: int)

@onready var _rows: VBoxContainer = $Panel/VBoxContainer
@onready var _close_button: Button = $Panel/CloseButton

## GameClock.paused value from right before this menu opened, restored on close.
var _was_clock_paused: bool = false

func _ready() -> void:
	visible = false
	_close_button.text = ObjectLoader.get_text("save.close_button")
	_build_rows()
	_close_button.pressed.connect(close)
	if not in_game:
		for row in _rows.get_children():
			(row.get_node("SaveButton") as Button).visible = false

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("cancel"):
		close()
		get_viewport().set_input_as_handled()

## Opens the menu, refreshes every slot's summary label, pauses the clock,
## and focuses the first row's Save button. Public: called by PauseMenu's
## Save/Load button (Step 20).
func open() -> void:
	_refresh_labels()
	visible = true
	if in_game:
		var clock: Node = get_node("/root/GameClock")
		_was_clock_paused = bool(clock.paused)
		clock.paused = true
	if _rows.get_child_count() > 0:
		var first_row: HBoxContainer = _rows.get_child(0) as HBoxContainer
		var focus_target: String = "SaveButton" if in_game else "LoadButton"
		(first_row.get_node(focus_target) as Button).grab_focus()
	get_node("/root/EventBus").menu_opened.emit()

## Closes the menu and restores GameClock's pause state to what it was before
## opening (skipped when `in_game` is false: no live game clock to touch).
func close() -> void:
	visible = false
	if in_game:
		get_node("/root/GameClock").paused = _was_clock_paused
	get_node("/root/EventBus").menu_closed.emit()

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
	if in_game:
		get_node("/root/SaveManager").load_slot(slot)
		close()
	else:
		load_slot_requested.emit(slot)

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
