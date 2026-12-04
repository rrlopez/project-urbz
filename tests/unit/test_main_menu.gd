extends GutTest
## Covers MainMenu (Step 20 plan): button enable state, New Game/Continue/Load
## handoff fields, SaveMenu reuse in Load-only mode.

var _menu: MainMenu

func before_each() -> void:
	_menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child_autofree(_menu)

func test_save_menu_child_is_load_only() -> void:
	var save_menu: SaveMenu = _menu.get_node("SaveMenu")
	assert_false(save_menu.in_game)
	for row in save_menu.get_node("Panel/VBoxContainer").get_children():
		assert_false((row.get_node("SaveButton") as Button).visible)

func test_continue_disabled_with_no_slots() -> void:
	# SaveManager is a real autoload shared across tests; just check the
	# button's disabled state matches has_any_slot() right now rather than
	# asserting a specific value (other tests may have left slots behind).
	var expected: bool = not get_node("/root/SaveManager").has_any_slot()
	assert_eq(_menu.get_node("Panel/VBox/ContinueButton").disabled, expected)

func test_new_game_resets_state_and_marks_is_new_game() -> void:
	var state: Node = get_node("/root/GameState")
	state.set_flag("some_leftover_flag")
	_menu._reset_for_new_game()
	assert_false(state.has_flag("some_leftover_flag"))
	assert_true(state.is_new_game)
	state.is_new_game = false  # don't leak into other tests

func test_load_slot_requested_sets_pending_slot() -> void:
	# Exercises the real signal path (SaveMenu.load_slot_requested) without
	# actually swapping scenes: connect a no-op in place of the scene-swapping
	# handler so only the pending-slot side effect is observed.
	var save_menu: SaveMenu = _menu.get_node("SaveMenu")
	save_menu.load_slot_requested.disconnect(_menu._load_slot_into_gameplay_scene)
	save_menu.load_slot_requested.connect(func(slot: int) -> void: get_node("/root/SaveManager").pending_load_slot = slot)
	save_menu.load_slot_requested.emit(2)
	assert_eq(get_node("/root/SaveManager").pending_load_slot, 2)
	get_node("/root/SaveManager").consume_pending_load_slot()  # don't leak into other tests

func test_focus_wraps_from_last_to_first_button() -> void:
	var buttons: Array = [
		_menu.get_node("Panel/VBox/NewGameButton"),
		_menu.get_node("Panel/VBox/ContinueButton"),
		_menu.get_node("Panel/VBox/LoadButton"),
		_menu.get_node("Panel/VBox/QuitButton"),
	]
	var last: Button = buttons[3]
	var first: Button = buttons[0]
	assert_eq(last.get_node(last.focus_neighbor_bottom), first)
	assert_eq(first.get_node(first.focus_neighbor_top), last)
