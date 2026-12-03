extends GutTest
## GameState.add_debt/set_promise/add_clue/debt_total (step-11 plan task 1),
## against the real GameClock/DataRegistry autoloads.

var _state: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_state.reset()

func after_each() -> void:
	_state.reset()

func test_add_debt_assigns_id_and_created_day() -> void:
	watch_signals(get_node("/root/EventBus"))
	var id: String = _state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small", "note_key": "debt.lola.first_week"})
	assert_eq(id, "d_001")
	assert_eq(_state.debts.size(), 1)
	var debt: Dictionary = _state.debts[0]
	assert_eq(debt.direction, "owed_to_player")
	assert_eq(debt.npc, "lola_pacing")
	assert_eq(debt.size, "small")
	assert_eq(debt.created_day, get_node("/root/GameClock").get_day_index())
	assert_signal_emitted(get_node("/root/EventBus"), "debt_added")

func test_add_debt_ids_increment() -> void:
	var id1: String = _state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	var id2: String = _state.add_debt({"direction": "owed_by_player", "npc": "jun_jun_pacheco", "size": "medium"})
	assert_eq(id1, "d_001")
	assert_eq(id2, "d_002")

func test_debt_total_sums_matching_direction_and_npc() -> void:
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "small"})
	_state.add_debt({"direction": "owed_to_player", "npc": "lola_pacing", "size": "medium"})
	_state.add_debt({"direction": "owed_by_player", "npc": "lola_pacing", "size": "large"})
	var expected: int = _state.debt_value("small") + _state.debt_value("medium")
	assert_eq(_state.debt_total("owed_to_player", "lola_pacing"), expected)
	assert_eq(_state.debt_total("owed_by_player", "lola_pacing"), _state.debt_value("large"))
	assert_eq(_state.debt_total("owed_to_player", "jun_jun_pacheco"), 0)

func test_debt_value_reads_debt_sizes_json() -> void:
	assert_true(_state.debt_value("small") > 0)
	assert_true(_state.debt_value("large") > _state.debt_value("small"))

func test_set_promise_inserts_new() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.set_promise({"id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9})
	assert_eq(_state.promises.size(), 1)
	assert_eq(_state.promises[0].state, "open")
	assert_signal_emitted(get_node("/root/EventBus"), "promise_changed")

func test_set_promise_updates_existing_by_id() -> void:
	_state.set_promise({"id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9})
	_state.set_promise({"id": "p_001", "state": "kept"})
	assert_eq(_state.promises.size(), 1)
	assert_eq(_state.promises[0].state, "kept")
	assert_eq(_state.promises[0].npc, "sol_camacho")

func test_add_clue_is_idempotent() -> void:
	watch_signals(get_node("/root/EventBus"))
	_state.add_clue("name_on_list")
	_state.add_clue("name_on_list")
	assert_eq(_state.clues.size(), 1)
	assert_signal_emit_count(get_node("/root/EventBus"), "clue_added", 2)
