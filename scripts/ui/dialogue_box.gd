class_name DialogueBox
extends CanvasLayer
## Focus-navigable dialogue UI: speaker name, line text, and either one button
## per visible choice or a single "continue" button for a no-choices node
## (pattern copied from action_list_menu.gd). Opens on
## EventBus.dialogue_started, rebuilds on dialogue_line_shown, closes on
## dialogue_ended. `cancel` is handled by DialogueRunner itself (Decision 3),
## not here. Keys 1-4 (InputMap dialogue_choice_1..4) and, only while this box
## is visible, controller X/Y (choices 1-2) / LB/RB (choices 3-4) also pick a
## choice (Decision 4 — no permanent InputMap rebind for the controller half).

@onready var _speaker_label: Label = $Panel/SpeakerLabel
@onready var _text_label: Label = $Panel/TextLabel
@onready var _choices_box: VBoxContainer = $Panel/ChoicesBox

var _is_choice_mode: bool = false

func _ready() -> void:
	visible = false
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.dialogue_started.connect(_on_dialogue_started)
	event_bus.dialogue_line_shown.connect(_on_dialogue_line_shown)
	event_bus.dialogue_ended.connect(_on_dialogue_ended)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _is_choice_mode:
		return
	var index: int = _choice_index_for_event(event)
	if index >= 0 and index < _choices_box.get_child_count():
		(_choices_box.get_child(index) as Button).pressed.emit()
		get_viewport().set_input_as_handled()

## Handler for EventBus.dialogue_started: shows the box (the first line follows via dialogue_line_shown).
func _on_dialogue_started(_dialogue_id: String) -> void:
	visible = true

## Handler for EventBus.dialogue_line_shown: refreshes speaker/text and rebuilds the choice/continue buttons.
func _on_dialogue_line_shown(speaker_id: String, text: String, choices: Array) -> void:
	_speaker_label.text = _speaker_display_name(speaker_id)
	_text_label.text = text
	_rebuild_choices(choices)

## Handler for EventBus.dialogue_ended: hides the box.
func _on_dialogue_ended(_dialogue_id: String) -> void:
	visible = false

## Returns speaker_id's data/npcs display_name (falls back to the raw id if
## unknown), or the localized "Narrator" label for the "narrator" speaker
## override (data_templates.md section 7, Step 21 readability pass).
func _speaker_display_name(speaker_id: String) -> String:
	if speaker_id == "narrator":
		return ObjectLoader.get_text("ui.dialogue.narrator")
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", speaker_id)
	return String(npc_data.get("display_name", speaker_id))

## Rebuilds the choice buttons: one per resolved choice string calling
## DialogueRunner.choose(i), or a single "continue" button calling
## DialogueRunner.continue_dialogue() when choices is empty.
func _rebuild_choices(choices: Array) -> void:
	for child in _choices_box.get_children():
		child.queue_free()
	var buttons: Array = []
	var dialogue_runner: Node = get_node("/root/DialogueRunner")
	if choices.is_empty():
		_is_choice_mode = false
		var button: Button = _make_button(ObjectLoader.get_text("ui.dialogue.continue"))
		button.pressed.connect(dialogue_runner.continue_dialogue)
		_choices_box.add_child(button)
		buttons.append(button)
	else:
		_is_choice_mode = true
		for i in range(choices.size()):
			var button: Button = _make_button(String(choices[i]))
			button.pressed.connect(dialogue_runner.choose.bind(i))
			_choices_box.add_child(button)
			buttons.append(button)
	_wire_focus_neighbors(buttons)
	if buttons.size() > 0:
		(buttons[0] as Button).grab_focus()

## Builds one focusable, mouse-hoverable Button with the given label.
func _make_button(label: String) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_ALL
	button.text = label
	button.mouse_entered.connect(button.grab_focus)
	return button

## Wires wrap-around up/down focus neighbors across buttons, same pattern as action_list_menu.gd.
func _wire_focus_neighbors(buttons: Array) -> void:
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)

## Maps an input event to a 0-based choice index: keyboard dialogue_choice_1..4
## (InputMap), or controller X/Y (0/1) and LB/RB (2/3) handled directly here
## (Decision 4 — active only while this box is visible, no permanent InputMap
## rebind for the controller half). Returns -1 for anything else.
func _choice_index_for_event(event: InputEvent) -> int:
	if event.is_action_pressed("dialogue_choice_1"):
		return 0
	if event.is_action_pressed("dialogue_choice_2"):
		return 1
	if event.is_action_pressed("dialogue_choice_3"):
		return 2
	if event.is_action_pressed("dialogue_choice_4"):
		return 3
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_X:
				return 0
			JOY_BUTTON_Y:
				return 1
			JOY_BUTTON_LEFT_SHOULDER:
				return 2
			JOY_BUTTON_RIGHT_SHOULDER:
				return 3
	return -1
