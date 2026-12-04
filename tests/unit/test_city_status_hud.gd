extends GutTest
## CityStatusHud reflects live city variable values (pattern: test_reputation_hud.gd).

var _hud: CityStatusHud

func before_each() -> void:
	get_node("/root/GameState").reset()
	_hud = load("res://scenes/ui/city_status_hud.tscn").instantiate()
	add_child_autofree(_hud)

func after_each() -> void:
	get_node("/root/GameState").reset()

func test_shows_seeded_starting_values() -> void:
	assert_true(_hud.get_node("Panel/VBox/HousingSecurityLabel").text.contains("55"))
	assert_true(_hud.get_node("Panel/VBox/FloodReadinessLabel").text.contains("30"))
	assert_true(_hud.get_node("Panel/VBox/CorruptionLevelLabel").text.contains("70"))
	assert_true(_hud.get_node("Panel/VBox/CommunityCohesionLabel").text.contains("50"))
	assert_true(_hud.get_node("Panel/VBox/EconomicHealthLabel").text.contains("45"))
	assert_true(_hud.get_node("Panel/VBox/InformationClimateLabel").text.contains("40"))

func test_city_var_changed_updates_label() -> void:
	get_node("/root/GameState").set_city("flood_readiness", 65.0)
	assert_true(_hud.get_node("Panel/VBox/FloodReadinessLabel").text.contains("65"))
