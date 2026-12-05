extends GutTest
## Tests for add_stat, add_growth_points, add_perk, add_title effects
## added in Step 21a (scripts/core/effect_runner.gd).

var _runner: EffectRunnerAutoload

func before_each() -> void:
	# Reset the autoload state so tests are independent.
	var gs: GameStateAutoload = get_node("/root/GameState") as GameStateAutoload
	gs.stats = {}
	gs.growth_points = 0
	gs.perks = []
	gs.titles = []
	_runner = EffectRunnerAutoload.new()
	add_child_autofree(_runner)

func test_add_stat_raises_stat() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["tapang"] = 3
	_runner.run_one({"add_stat": {"stat": "tapang", "amount": 2}})
	assert_eq((get_node("/root/GameState") as GameStateAutoload).get_stat("tapang"), 5)

func test_add_stat_clamps_at_10() -> void:
	(get_node("/root/GameState") as GameStateAutoload).stats["tapang"] = 9
	_runner.run_one({"add_stat": {"stat": "tapang", "amount": 5}})
	assert_eq((get_node("/root/GameState") as GameStateAutoload).get_stat("tapang"), 10)

func test_add_growth_points_increases_balance() -> void:
	(get_node("/root/GameState") as GameStateAutoload).growth_points = 1
	_runner.run_one({"add_growth_points": 2})
	assert_eq((get_node("/root/GameState") as GameStateAutoload).growth_points, 3)

func test_add_perk_adds_to_perks() -> void:
	_runner.run_one({"add_perk": "thrifty_cook"})
	assert_true((get_node("/root/GameState") as GameStateAutoload).perks.has("thrifty_cook"))

func test_add_title_adds_to_titles() -> void:
	_runner.run_one({"add_title": "suki_ng_palengke"})
	assert_true((get_node("/root/GameState") as GameStateAutoload).titles.has("suki_ng_palengke"))

func test_add_growth_points_emits_signal() -> void:
	watch_signals(get_node("/root/EventBus"))
	_runner.run_one({"add_growth_points": 1})
	assert_signal_emitted(get_node("/root/EventBus"), "growth_points_changed")
