extends GutTest

var _player: PlayerController
var _consequences: NeedConsequences

func before_each() -> void:
	_player = load("res://scenes/characters/player_placeholder.tscn").instantiate()
	add_child_autofree(_player)
	_consequences = NeedConsequences.new()
	_player.add_child(_consequences)

func test_energy_critical_sets_speed_multiplier() -> void:
	_consequences._on_need_critical_changed("energy", true)
	assert_eq(_player.speed_multiplier, _consequences.tuning.energy_critical_speed_multiplier)

func test_energy_recovers_sets_speed_multiplier_to_one() -> void:
	_consequences._on_need_critical_changed("energy", true)
	_consequences._on_need_critical_changed("energy", false)
	assert_eq(_player.speed_multiplier, 1.0)

func test_other_need_critical_does_not_change_speed_multiplier() -> void:
	_consequences._on_need_critical_changed("hunger", true)
	assert_eq(_player.speed_multiplier, 1.0)
