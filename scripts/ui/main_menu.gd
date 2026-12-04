class_name MainMenu
extends CanvasLayer
## Opening menu (project.godot run/main_scene, Step 20): New Game / Continue /
## Load / Quit, focus-navigable. New Game resets GameState/GameClock/Needs,
## marks GameState.is_new_game, and swaps to the gameplay scene (which fires
## EventBus.game_started_new from its own _ready, see godot-api-notes.md
## 2026-12-04). Continue loads whichever save (manual slots + autosave) has
## the newest timestamp (Decision 4, no overwrite-confirmation anywhere in
## this step). Load reuses the SaveMenu scene's rows, but repurposed here to
## only ever Load (never Save, since there's no live game yet to save).

@export var gameplay_scene: String = "res://scenes/districts/tabing_ilog_test.tscn"

@onready var _new_game_button: Button = $Panel/VBox/NewGameButton
@onready var _continue_button: Button = $Panel/VBox/ContinueButton
@onready var _load_button: Button = $Panel/VBox/LoadButton
@onready var _quit_button: Button = $Panel/VBox/QuitButton
@onready var _save_menu: SaveMenu = $SaveMenu

func _ready() -> void:
	_new_game_button.text = ObjectLoader.get_text("main_menu.new_game_button")
	_continue_button.text = ObjectLoader.get_text("main_menu.continue_button")
	_load_button.text = ObjectLoader.get_text("main_menu.load_button")
	_quit_button.text = ObjectLoader.get_text("main_menu.quit_button")
	var save_manager: Node = get_node("/root/SaveManager")
	_continue_button.disabled = not save_manager.has_any_slot()
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_load_button.pressed.connect(_on_load_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_chain_focus()
	_new_game_button.grab_focus()
	_save_menu.load_slot_requested.connect(_load_slot_into_gameplay_scene)

## Resets GameState/GameClock/Needs, marks is_new_game, and loads the
## gameplay scene (Step 20: `New Game -> GameState.reset(), clock reset, load
## district scene, emit game_started_new`, emitted from the new scene itself).
func _on_new_game_pressed() -> void:
	_reset_for_new_game()
	get_tree().change_scene_to_file(gameplay_scene)

## The reset/flag part of New Game, split out from the scene swap so it can
## be unit-tested without actually calling change_scene_to_file.
func _reset_for_new_game() -> void:
	get_node("/root/GameState").reset()
	get_node("/root/GameClock").reset()
	get_node("/root/Needs").reset()
	get_node("/root/GameState").is_new_game = true

## Loads the gameplay scene with the newest-timestamped save pending (Decision 4).
func _on_continue_pressed() -> void:
	var slot: int = get_node("/root/SaveManager").newest_slot()
	if slot < 0:
		return
	_load_slot_into_gameplay_scene(slot)

## Opens the reused SaveMenu's rows for picking a specific manual slot to load.
func _on_load_pressed() -> void:
	_save_menu.open()

func _on_quit_pressed() -> void:
	get_tree().quit()

## Handler for SaveMenu.load_slot_requested (emitted instead of SaveMenu
## calling SaveManager.load_slot itself, since `in_game = false` here means
## there's no live gameplay scene yet to load into): stashes the slot on
## SaveManager and swaps to the gameplay scene, which loads it from its own
## _ready() (godot-api-notes.md 2026-12-04).
func _load_slot_into_gameplay_scene(slot: int) -> void:
	get_node("/root/SaveManager").pending_load_slot = slot
	get_tree().change_scene_to_file(gameplay_scene)

## Chains Up/Down focus between the 4 buttons, wrapping top-to-bottom (same
## pattern as debug_panel.gd/save_menu.gd/pause_menu.gd).
func _chain_focus() -> void:
	var buttons: Array = [_new_game_button, _continue_button, _load_button, _quit_button]
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)
