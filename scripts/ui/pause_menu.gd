class_name PauseMenu
extends CanvasLayer
## Focus-navigable pause menu: Resume / Save-Load (opens the sibling SaveMenu,
## Step 20) / Main Menu / Quit. Owns the `pause` InputMap action (SaveMenu no
## longer opens itself on it); does not open while a dialogue or the
## Kuwaderno is open (same guard pattern as kuwaderno.gd/dialogue_runner.gd).
## Pauses GameClock while open, restoring the prior pause state on Resume/close.

@export var save_menu_path: NodePath
@export var main_menu_scene: String = "res://scenes/ui/main_menu.tscn"

@onready var _resume_button: Button = $Panel/VBox/ResumeButton
@onready var _save_load_button: Button = $Panel/VBox/SaveLoadButton
@onready var _main_menu_button: Button = $Panel/VBox/MainMenuButton
@onready var _quit_button: Button = $Panel/VBox/QuitButton

## GameClock.paused value from right before this menu opened, restored on close.
var _was_clock_paused: bool = false

func _ready() -> void:
	visible = false
	_resume_button.text = ObjectLoader.get_text("pause.resume_button")
	_save_load_button.text = ObjectLoader.get_text("pause.save_load_button")
	_main_menu_button.text = ObjectLoader.get_text("pause.main_menu_button")
	_quit_button.text = ObjectLoader.get_text("pause.quit_button")
	_resume_button.pressed.connect(close)
	_save_load_button.pressed.connect(_on_save_load_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_chain_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pause"):
		_open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("cancel"):
		close()
		get_viewport().set_input_as_handled()

## Opens the menu (no-op while a dialogue is open, same guard as
## kuwaderno.gd's _open()): pauses GameClock (remembering its prior state)
## and focuses Resume.
func _open() -> void:
	if bool(get_node("/root/DialogueRunner").get("is_open")):
		return
	visible = true
	var clock: Node = get_node("/root/GameClock")
	_was_clock_paused = bool(clock.paused)
	clock.paused = true
	_resume_button.grab_focus()
	get_node("/root/EventBus").menu_opened.emit()

## Closes the menu and restores GameClock's prior pause state.
func close() -> void:
	visible = false
	get_node("/root/GameClock").paused = _was_clock_paused
	get_node("/root/EventBus").menu_closed.emit()

## Opens the sibling SaveMenu (Step 20: SaveMenu.open() is public, no longer
## self-triggered by `pause`); hides this menu underneath it.
func _on_save_load_pressed() -> void:
	visible = false
	get_node("/root/EventBus").menu_closed.emit()
	(get_node(save_menu_path) as Node).call("open")

func _on_main_menu_pressed() -> void:
	get_node("/root/EventBus").main_menu_requested.emit()
	get_tree().change_scene_to_file(main_menu_scene)

func _on_quit_pressed() -> void:
	get_tree().quit()

## Chains Up/Down focus between the 4 buttons, wrapping top-to-bottom (same
## pattern as debug_panel.gd/save_menu.gd).
func _chain_focus() -> void:
	var buttons: Array = [_resume_button, _save_load_button, _main_menu_button, _quit_button]
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)
