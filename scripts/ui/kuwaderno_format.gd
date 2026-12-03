class_name KuwadernoFormat
extends RefCounted
## Pure, static Kuwaderno UI formatting/layout math (kuwaderno.md). No
## autoload access — KuwadernoPanel (scripts/ui/kuwaderno.gd) holds state and
## calls into this, same pattern as DialogueLogic/ScheduleResolver. Testable
## without a scene tree.

## Fixed auto-grid card size/margin for the clue board (Decision 6: auto
## layout, no drag/drop).
const CARD_SIZE: Vector2 = Vector2(160.0, 100.0)
const CARD_MARGIN: Vector2 = Vector2(20.0, 20.0)
const CARD_COLUMNS: int = 4

## Builds one display row string for a debt: "kuwaderno.debt.<direction>" (%s
## npc display name, %s size label) with an optional note appended via
## "kuwaderno.debt.note" (%s note text), when note_key resolves in texts.
static func debt_row_text(debt: Dictionary, npc_display_name: String, texts: Dictionary) -> String:
	var direction: String = String(debt.get("direction", ""))
	var size_key: String = "kuwaderno.debt.size.%s" % String(debt.get("size", ""))
	var size_label: String = String(texts.get(size_key, String(debt.get("size", ""))))
	var row_key: String = "kuwaderno.debt.%s" % direction
	var row_template: String = String(texts.get(row_key, row_key))
	var row: String = row_template % [npc_display_name, size_label]
	var note_key: String = String(debt.get("note_key", ""))
	if not note_key.is_empty() and texts.has(note_key):
		row += " — %s" % String(texts[note_key])
	return row

## Builds one display row string for a promise: "kuwaderno.promise.row" (%s
## npc display name, %s promise text, %s due day or "kuwaderno.promise.no_due_day",
## %s state label from "kuwaderno.promise.state.<state>").
static func promise_row_text(promise: Dictionary, npc_display_name: String, texts: Dictionary) -> String:
	var text_key: String = String(promise.get("text_key", ""))
	var promise_text: String = String(texts.get(text_key, text_key))
	var due_day_variant: Variant = promise.get("due_day")
	var due_day_text: String
	if due_day_variant == null:
		due_day_text = String(texts.get("kuwaderno.promise.no_due_day", "kuwaderno.promise.no_due_day"))
	else:
		due_day_text = str(int(due_day_variant))
	var state: String = String(promise.get("state", "open"))
	var state_key: String = "kuwaderno.promise.state.%s" % state
	var state_label: String = String(texts.get(state_key, state))
	var template: String = String(texts.get("kuwaderno.promise.row", "kuwaderno.promise.row"))
	return template % [npc_display_name, promise_text, due_day_text, state_label]

## Returns the top-left position of card index `i` in the auto-grid clue board
## (CARD_COLUMNS wide, CARD_SIZE cells, CARD_MARGIN gutters on all sides).
static func card_position(i: int) -> Vector2:
	var col: int = i % CARD_COLUMNS
	var row: int = i / CARD_COLUMNS
	return CARD_MARGIN + Vector2(col * (CARD_SIZE.x + CARD_MARGIN.x), row * (CARD_SIZE.y + CARD_MARGIN.y))

## Returns the center point of card index i (for drawing connecting strings).
static func card_center(i: int) -> Vector2:
	return card_position(i) + CARD_SIZE * 0.5

## Returns index pairs [i, j] (into clue_ids, in order) for every
## pinned_connections entry whose "from"/"to" are both in clue_ids. Skips
## connections referencing a clue not yet collected (display-only strings,
## Decision 6 — no editing here).
static func connection_index_pairs(clue_ids: PackedStringArray, pinned_connections: Array) -> Array:
	var pairs: Array = []
	for connection_variant in pinned_connections:
		var connection: Dictionary = connection_variant
		var from_index: int = clue_ids.find(String(connection.get("from", "")))
		var to_index: int = clue_ids.find(String(connection.get("to", "")))
		if from_index >= 0 and to_index >= 0:
			pairs.append([from_index, to_index])
	return pairs

## Returns the unique npc ids referenced by debts and promises, in first-seen
## order (Decision/open-question 7: People tab content before Step 12
## relationships — debts/promises participants plus faction standings).
static func people_npc_ids(debts: Array, promises: Array) -> PackedStringArray:
	var seen: Dictionary = {}
	var ids: PackedStringArray = PackedStringArray()
	for debt_variant in debts:
		var npc: String = String((debt_variant as Dictionary).get("npc", ""))
		if not npc.is_empty() and not seen.has(npc):
			seen[npc] = true
			ids.append(npc)
	for promise_variant in promises:
		var npc: String = String((promise_variant as Dictionary).get("npc", ""))
		if not npc.is_empty() and not seen.has(npc):
			seen[npc] = true
			ids.append(npc)
	return ids
