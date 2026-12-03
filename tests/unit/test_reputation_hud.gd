extends GutTest

var _hud: ReputationHud

func before_each() -> void:
	get_node("/root/GameState").reset()
	_hud = load("res://scenes/ui/reputation_hud.tscn").instantiate()
	add_child_autofree(_hud)

func after_each() -> void:
	get_node("/root/GameState").reset()

func test_shows_starting_zero_values() -> void:
	assert_true(_hud.get_node("Panel/VBox/TrustLabel").text.contains("0"))
	assert_true(_hud.get_node("Panel/VBox/InfluenceLabel").text.contains("0"))

func test_trust_changed_updates_label() -> void:
	get_node("/root/GameState").add_trust(7)
	assert_true(_hud.get_node("Panel/VBox/TrustLabel").text.contains("7"))

func test_influence_changed_updates_label() -> void:
	get_node("/root/GameState").add_influence(12)
	assert_true(_hud.get_node("Panel/VBox/InfluenceLabel").text.contains("12"))
