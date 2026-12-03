class_name ClueBoard
extends Control
## Auto-grid clue card board for the Kuwaderno's Clues tab (kuwaderno.md): one
## focusable Button per collected clue, laid out via KuwadernoFormat's fixed
## grid (Decision 6: auto layout, no drag/drop), with pinned_connections drawn
## as connecting lines in _draw() (display-only strings, not player-editable).

var _pairs: Array = []

func _draw() -> void:
	for pair_variant in _pairs:
		var pair: Array = pair_variant
		draw_line(KuwadernoFormat.card_center(pair[0]), KuwadernoFormat.card_center(pair[1]), Color.YELLOW, 2.0)

## Rebuilds one card Button per entry in clue_ids (GameState.clues keys, in
## insertion order), positioned via KuwadernoFormat.card_position, titled from
## "clue.<id>.title" (falls back to the raw id), and recomputes the connecting
## line pairs from pinned_connections for the next _draw().
func rebuild(clue_ids: PackedStringArray, pinned_connections: Array, texts: Dictionary) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_pairs = KuwadernoFormat.connection_index_pairs(clue_ids, pinned_connections)
	var buttons: Array = []
	for i in range(clue_ids.size()):
		var clue_id: String = clue_ids[i]
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.position = KuwadernoFormat.card_position(i)
		button.size = KuwadernoFormat.CARD_SIZE
		button.text = String(texts.get("clue.%s.title" % clue_id, clue_id))
		button.mouse_entered.connect(button.grab_focus)
		add_child(button)
		buttons.append(button)
	_wire_focus_neighbors(buttons)
	queue_redraw()

## Wires left/right focus neighbors across the cards in grid order (wrapping),
## same pattern as action_list_menu.gd's up/down chain.
func _wire_focus_neighbors(buttons: Array) -> void:
	if buttons.size() < 2:
		return
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_right = button.get_path_to(next_button)
		button.focus_neighbor_left = button.get_path_to(prev_button)
