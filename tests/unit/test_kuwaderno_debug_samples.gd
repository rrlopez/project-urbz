extends GutTest
## DebugPanel's "Add Kuwaderno Samples" button populates 3 clues and 2 debts
## (+1 pinned connection) from data/debug/kuwaderno_samples.json (kuwaderno.md
## demo requirement, step-11 plan task 9).

var _panel: DebugPanel
var _state: Node

func before_each() -> void:
	_state = get_node("/root/GameState")
	_state.reset()
	_panel = load("res://scenes/ui/debug_panel.tscn").instantiate()
	add_child_autofree(_panel)

func after_each() -> void:
	_state.reset()

func test_button_adds_three_clues_and_two_debts() -> void:
	var button: Button = _panel.get_node("Panel/VBox/KuwadernoSamplesButton")
	button.pressed.emit()
	assert_eq(_state.clues.size(), 3)
	assert_eq(_state.debts.size(), 2)
	assert_eq(_state.pinned_connections.size(), 1)

func test_button_adds_debts_in_both_directions() -> void:
	var button: Button = _panel.get_node("Panel/VBox/KuwadernoSamplesButton")
	button.pressed.emit()
	var directions: Array = []
	for debt_variant in _state.debts:
		directions.append((debt_variant as Dictionary).get("direction"))
	assert_true(directions.has("owed_to_player"))
	assert_true(directions.has("owed_by_player"))

func test_trust_and_influence_debug_buttons() -> void:
	var trust_plus: Button = _panel.get_node("Panel/VBox/TrustPlusButton")
	var influence_minus: Button = _panel.get_node("Panel/VBox/InfluenceMinusButton")
	trust_plus.pressed.emit()
	influence_minus.pressed.emit()
	assert_eq(_state.trust, 10)
	assert_eq(_state.influence, -10)
