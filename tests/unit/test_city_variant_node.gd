extends GutTest
## CityVariantNode visibility toggles on EventBus.city_world_state_changed
## (step16-plan.md task 4).

func before_each() -> void:
	get_node("/root/GameState").reset()
	get_node("/root/CityVisuals").recompute()

func after_each() -> void:
	get_node("/root/GameState").reset()
	get_node("/root/CityVisuals").recompute()

func test_visible_when_world_state_active_on_ready() -> void:
	var node: CityVariantNode = CityVariantNode.new()
	node.world_state = "drains_clogged_visible"
	get_node("/root/GameState").set_city("flood_readiness", 15.0)
	add_child_autofree(node)
	assert_true(node.visible)

func test_hidden_when_world_state_inactive_on_ready() -> void:
	var node: CityVariantNode = CityVariantNode.new()
	node.world_state = "drains_clogged_visible"
	add_child_autofree(node)
	assert_false(node.visible)

func test_toggles_visible_on_transition_signal() -> void:
	var node: CityVariantNode = CityVariantNode.new()
	node.world_state = "drains_clogged_visible"
	add_child_autofree(node)
	assert_false(node.visible)
	get_node("/root/GameState").set_city("flood_readiness", 15.0)
	assert_true(node.visible)
	get_node("/root/GameState").set_city("flood_readiness", 50.0)
	assert_false(node.visible)

func test_show_when_active_false_inverts_visibility() -> void:
	var node: CityVariantNode = CityVariantNode.new()
	node.world_state = "drains_clogged_visible"
	node.show_when_active = false
	add_child_autofree(node)
	assert_true(node.visible)
	get_node("/root/GameState").set_city("flood_readiness", 15.0)
	assert_false(node.visible)
