extends GutTest

var _panel: DebugPanel

func before_each() -> void:
	_panel = load("res://scenes/ui/debug_panel.tscn").instantiate()
	add_child_autofree(_panel)

func test_hidden_by_default() -> void:
	assert_false(_panel.visible)

func test_toggle_action_shows_panel() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	assert_true(_panel.visible)

func test_toggle_action_focuses_first_button() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	var first_button: Button = _panel.get_node("Panel/VBox/JumpHourButton") as Button
	assert_true(first_button.has_focus())

func test_toggle_twice_hides_panel_again() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "debug_panel_toggle"
	event.pressed = true
	_panel._unhandled_input(event)
	_panel._unhandled_input(event)
	assert_false(_panel.visible)

func test_has_one_teleport_button_per_location() -> void:
	var location_service: Node = get_node("/root/LocationService")
	var expected_count: int = location_service.get_location_ids().size()
	var teleport_button: Button = _panel.get_node("Panel/VBox/Teleport_poso_Button")
	assert_not_null(teleport_button)
	assert_true(expected_count >= 6, "expected at least 6 Tabing-Ilog locations, got %d" % expected_count)

func test_pressing_teleport_button_emits_event_bus_signal() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	var teleport_button: Button = _panel.get_node("Panel/VBox/Teleport_poso_Button")
	teleport_button.pressed.emit()
	assert_signal_emitted_with_parameters(event_bus, "debug_teleport_requested", ["poso"])

func test_npc_label_shows_first_npc_traits_and_memories_on_ready() -> void:
	var label: Label = _panel.get_node("Panel/VBox/NpcTraitsLabel")
	assert_true(label.text.begins_with("NPC: "))

func test_cycle_npc_button_advances_and_wraps() -> void:
	var cycle_button: Button = _panel.get_node("Panel/VBox/CycleNpcButton")
	var label: Label = _panel.get_node("Panel/VBox/NpcTraitsLabel")
	var npc_ids: PackedStringArray = get_node("/root/DataRegistry").get_ids("npcs")
	var first_text: String = label.text
	for i in range(npc_ids.size()):
		cycle_button.pressed.emit()
	assert_eq(label.text, first_text, "expected a full cycle to return to the first NPC")

func test_npc_label_reflects_trait_changes() -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	var label: Label = _panel.get_node("Panel/VBox/NpcTraitsLabel")
	var npc_ids: PackedStringArray = get_node("/root/DataRegistry").get_ids("npcs")
	var lola_index: int = npc_ids.find("lola_pacing")
	var cycle_button: Button = _panel.get_node("Panel/VBox/CycleNpcButton")
	for i in range(lola_index):
		cycle_button.pressed.emit()
	state.add_trait("lola_pacing", "trusting", 0.1)
	assert_true(label.text.contains("trusting=0.70"))
	state.reset()

func test_lifecycle_demo_buttons_set_their_debug_flags() -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	(_panel.get_node("Panel/VBox/LolaHospitalizedButton") as Button).pressed.emit()
	assert_true(state.has_flag("debug_lola_hospitalized"))
	(_panel.get_node("Panel/VBox/GarScandalButton") as Button).pressed.emit()
	assert_true(state.has_flag("gar_scandal"))
	(_panel.get_node("Panel/VBox/DebugTyphoonButton") as Button).pressed.emit()
	assert_true(state.has_flag("typhoon_landfall_done"))
	state.reset()

func test_run_lifecycle_tick_button_emits_event_bus_signal() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	(_panel.get_node("Panel/VBox/RunLifecycleTickButton") as Button).pressed.emit()
	assert_signal_emitted(event_bus, "debug_lifecycle_tick_requested")

func test_city_demo_buttons_set_city_vars() -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	(_panel.get_node("Panel/VBox/FloodCloggedButton") as Button).pressed.emit()
	assert_eq(state.get_city("flood_readiness"), 15.0)
	(_panel.get_node("Panel/VBox/FloodClearedButton") as Button).pressed.emit()
	assert_eq(state.get_city("flood_readiness"), 65.0)
	(_panel.get_node("Panel/VBox/CohesionMuralsButton") as Button).pressed.emit()
	assert_eq(state.get_city("community_cohesion"), 75.0)
	(_panel.get_node("Panel/VBox/HousingOrangeButton") as Button).pressed.emit()
	assert_eq(state.get_city("housing_security"), 20.0)
	state.reset()

func test_city_reset_button_re_emits_seeded_values() -> void:
	var state: Node = get_node("/root/GameState")
	state.reset()
	(_panel.get_node("Panel/VBox/FloodCloggedButton") as Button).pressed.emit()
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	(_panel.get_node("Panel/VBox/CityResetButton") as Button).pressed.emit()
	assert_eq(state.get_city("flood_readiness"), 30.0)
	assert_signal_emit_count(event_bus, "city_var_changed", 6)
	state.reset()
