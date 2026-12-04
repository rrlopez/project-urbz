extends GutTest
## Pure DiscoveryLogic.should_reveal: locations membership + appear_when
## (step-17 plan task 5).

func test_false_when_no_discovery_field() -> void:
	var matcher: Callable = func(_c: Variant) -> bool: return true
	assert_false(DiscoveryLogic.should_reveal({}, "tricycle_terminal", matcher))

func test_false_when_location_not_listed() -> void:
	var npc_data: Dictionary = {"discovery": {"locations": ["poso"], "appear_when": {}}}
	var matcher: Callable = func(_c: Variant) -> bool: return true
	assert_false(DiscoveryLogic.should_reveal(npc_data, "tricycle_terminal", matcher))

func test_false_when_appear_when_fails() -> void:
	var npc_data: Dictionary = {"discovery": {"locations": ["tricycle_terminal"], "appear_when": {"flag": "x"}}}
	var matcher: Callable = func(_c: Variant) -> bool: return false
	assert_false(DiscoveryLogic.should_reveal(npc_data, "tricycle_terminal", matcher))

func test_true_when_location_matches_and_appear_when_passes() -> void:
	var npc_data: Dictionary = {"discovery": {"locations": ["tricycle_terminal"], "appear_when": {"flag": "x"}}}
	var matcher: Callable = func(_c: Variant) -> bool: return true
	assert_true(DiscoveryLogic.should_reveal(npc_data, "tricycle_terminal", matcher))
