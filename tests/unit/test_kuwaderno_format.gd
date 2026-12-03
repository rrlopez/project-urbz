extends GutTest
## KuwadernoFormat pure static math (step-11 plan task 5): debt/promise row
## text, clue card grid positions, connection pairs, People npc list.

const TEXTS: Dictionary = {
	"kuwaderno.debt.owed_to_player": "%s owes you: %s",
	"kuwaderno.debt.owed_by_player": "You owe %s: %s",
	"kuwaderno.debt.size.small": "Small",
	"kuwaderno.debt.size.large": "Large",
	"kuwaderno.promise.row": "%s: %s (due day %s) [%s]",
	"kuwaderno.promise.no_due_day": "no deadline",
	"kuwaderno.promise.state.open": "Open",
	"kuwaderno.promise.state.kept": "Kept",
	"debt.lola.note": "Covering the first week.",
	"promise.sol.clinic_saturday": "Help at the clinic on Saturday.",
}

func test_debt_row_text_owed_to_player() -> void:
	var debt: Dictionary = {"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"}
	assert_eq(KuwadernoFormat.debt_row_text(debt, "Lola Pacing", TEXTS), "Lola Pacing owes you: Small")

func test_debt_row_text_owed_by_player_with_note() -> void:
	var debt: Dictionary = {"direction": "owed_by_player", "npc": "lola_pacing", "size": "large", "note_key": "debt.lola.note"}
	assert_eq(KuwadernoFormat.debt_row_text(debt, "Lola Pacing", TEXTS), "You owe Lola Pacing: Large — Covering the first week.")

func test_promise_row_text_with_due_day() -> void:
	var promise: Dictionary = {"npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9, "state": "open"}
	assert_eq(KuwadernoFormat.promise_row_text(promise, "Sol Camacho", TEXTS), "Sol Camacho: Help at the clinic on Saturday. (due day 9) [Open]")

func test_promise_row_text_without_due_day() -> void:
	var promise: Dictionary = {"npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": null, "state": "kept"}
	assert_eq(KuwadernoFormat.promise_row_text(promise, "Sol Camacho", TEXTS), "Sol Camacho: Help at the clinic on Saturday. (due day no deadline) [Kept]")

func test_card_position_grid_wraps_at_columns() -> void:
	var p0: Vector2 = KuwadernoFormat.card_position(0)
	var p1: Vector2 = KuwadernoFormat.card_position(1)
	var p_wrap: Vector2 = KuwadernoFormat.card_position(KuwadernoFormat.CARD_COLUMNS)
	assert_eq(p0, KuwadernoFormat.CARD_MARGIN)
	assert_true(p1.x > p0.x)
	assert_eq(p1.y, p0.y)
	assert_eq(p_wrap.x, p0.x)
	assert_true(p_wrap.y > p0.y)

func test_connection_index_pairs_skips_uncollected_clues() -> void:
	var clue_ids: PackedStringArray = ["name_on_list", "stamp_clerk_rumor"]
	var connections: Array = [
		{"from": "name_on_list", "to": "stamp_clerk_rumor"},
		{"from": "name_on_list", "to": "not_collected_yet"},
	]
	var pairs: Array = KuwadernoFormat.connection_index_pairs(clue_ids, connections)
	assert_eq(pairs.size(), 1)
	assert_eq(pairs[0], [0, 1])

func test_people_npc_ids_deduplicates_and_preserves_order() -> void:
	var debts: Array = [
		{"npc": "lola_pacing"},
		{"npc": "jun_jun_pacheco"},
	]
	var promises: Array = [
		{"npc": "lola_pacing"},
		{"npc": "sol_camacho"},
	]
	var ids: PackedStringArray = KuwadernoFormat.people_npc_ids(debts, promises)
	assert_eq(ids, PackedStringArray(["lola_pacing", "jun_jun_pacheco", "sol_camacho"]))
