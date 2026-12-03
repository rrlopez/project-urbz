extends GutTest

var _hud: NeedsHud

func before_each() -> void:
	_hud = load("res://scenes/ui/needs_hud.tscn").instantiate()
	add_child_autofree(_hud)

func test_builds_six_rows() -> void:
	assert_eq(_hud._rows.size(), 6)

func test_need_changed_updates_bar_value() -> void:
	_hud._on_need_changed("hunger", 42.0)
	var bar: ProgressBar = _hud._rows["hunger"]["bar"]
	assert_eq(bar.value, 42.0)

func test_critical_changed_tints_bar_red() -> void:
	_hud._on_need_critical_changed("hunger", true)
	var bar: ProgressBar = _hud._rows["hunger"]["bar"]
	assert_eq(bar.modulate, Color.RED)

func test_critical_recovery_restores_bar_color() -> void:
	_hud._on_need_critical_changed("hunger", true)
	_hud._on_need_critical_changed("hunger", false)
	var bar: ProgressBar = _hud._rows["hunger"]["bar"]
	assert_eq(bar.modulate, Color.WHITE)
