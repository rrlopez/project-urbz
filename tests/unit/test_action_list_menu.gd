extends GutTest

var _menu: ActionListMenu
var _target: Interactable

func before_each() -> void:
	_menu = load("res://scenes/ui/action_list_menu.tscn").instantiate()
	add_child_autofree(_menu)
	_target = load("res://scenes/interaction/interactable.tscn").instantiate()
	_target.object_id = "water_pump_poso"
	add_child_autofree(_target)
	_target._load_definition()

func test_opening_focuses_first_button() -> void:
	_menu._on_action_list_requested(_target)
	assert_true(_menu.visible)
	var list: VBoxContainer = _menu.get_node("Panel/VBoxContainer")
	assert_eq(list.get_child_count(), 2)
	assert_true((list.get_child(0) as Button).has_focus())

func test_focus_wraps_from_last_to_first() -> void:
	_menu._on_action_list_requested(_target)
	var list: VBoxContainer = _menu.get_node("Panel/VBoxContainer")
	var first: Button = list.get_child(0) as Button
	var last: Button = list.get_child(list.get_child_count() - 1) as Button
	assert_eq(last.focus_neighbor_bottom, last.get_path_to(first))
	assert_eq(first.focus_neighbor_top, first.get_path_to(last))

func test_cancel_closes_menu() -> void:
	_menu._on_action_list_requested(_target)
	assert_true(_menu.visible)
	_menu._close()
	assert_false(_menu.visible)
