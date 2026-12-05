class_name DebugPanel
extends CanvasLayer
## Dev-only panel (only instantiated when OS.is_debug_build() is true) for jumping the
## clock and forcing day types. Toggled by the debug_panel_toggle action (F1), distinct
## from Step 2's debug_toggle (F2) input-device overlay. Focus-navigable.

@onready var _buttons: VBoxContainer = $Panel/VBox

## Current state of the NPC activity Label3D toggle (hidden by default, npc-schedules.md).
var _npc_activity_visible: bool = false
## Index into DataRegistry.get_ids("npcs") of the NPC currently shown in NpcTraitsLabel.
var _npc_cycle_index: int = 0

func _ready() -> void:
	visible = false
	var _bg_style := StyleBoxFlat.new()
	_bg_style.bg_color = Color(0.07, 0.07, 0.10, 0.93)
	$Panel.add_theme_stylebox_override("panel", _bg_style)
	_wire_button("SaveSlot1Button", "debug.save_slot_1", _on_save_slot_1_pressed)
	_wire_button("LoadSlot1Button", "debug.load_slot_1", _on_load_slot_1_pressed)
	_wire_button("JumpHourButton", "debug.jump_hour", _on_jump_hour_pressed)
	_wire_button("JumpDayButton", "debug.jump_day", _on_jump_day_pressed)
	_wire_button("ForceWeekdayButton", "debug.force_weekday", _on_force_weekday_pressed)
	_wire_button("ForceWeekendButton", "debug.force_weekend", _on_force_weekend_pressed)
	_wire_button("ForcePaydayButton", "debug.force_payday", _on_force_payday_pressed)
	_wire_button("ClearForceButton", "debug.clear_force", _on_clear_force_pressed)
	_wire_button("ToggleNpcActivityButton", "debug.toggle_npc_activity", _on_toggle_npc_activity_pressed)
	_wire_button("KuwadernoSamplesButton", "debug.kuwaderno_samples", _on_kuwaderno_samples_pressed)
	_wire_button("TrustPlusButton", "debug.trust_plus", _on_trust_plus_pressed)
	_wire_button("TrustMinusButton", "debug.trust_minus", _on_trust_minus_pressed)
	_wire_button("InfluencePlusButton", "debug.influence_plus", _on_influence_plus_pressed)
	_wire_button("InfluenceMinusButton", "debug.influence_minus", _on_influence_minus_pressed)
	_wire_button("CycleNpcButton", "debug.cycle_npc", _on_cycle_npc_pressed)
	_wire_button("LolaHospitalizedButton", "debug.lola_hospitalized", _on_lola_hospitalized_pressed)
	_wire_button("LolaRecoversButton", "debug.lola_recovers", _on_lola_recovers_pressed)
	_wire_button("GarScandalButton", "debug.gar_scandal", _on_gar_scandal_pressed)
	_wire_button("DebugTyphoonButton", "debug.typhoon", _on_debug_typhoon_pressed)
	_wire_button("RunLifecycleTickButton", "debug.run_lifecycle_tick", _on_run_lifecycle_tick_pressed)
	_wire_button("FloodCloggedButton", "debug.city_flood_clogged", _on_flood_clogged_pressed)
	_wire_button("FloodClearedButton", "debug.city_flood_cleared", _on_flood_cleared_pressed)
	_wire_button("CohesionMuralsButton", "debug.city_cohesion_murals", _on_cohesion_murals_pressed)
	_wire_button("HousingOrangeButton", "debug.city_housing_orange", _on_housing_orange_pressed)
	_wire_button("CityResetButton", "debug.city_reset", _on_city_reset_pressed)
	_wire_button("StartBarkerRumorButton", "debug.start_barker_rumor", _on_start_barker_rumor_pressed)
	_wire_button("CorrectBarkerRumorButton", "debug.correct_barker_rumor", _on_correct_barker_rumor_pressed)
	_wire_button("ForceTime1500WeekdayButton", "debug.force_time_1500_weekday", _on_force_time_1500_weekday_pressed)
	_wire_button("ForceWebAct1ClearanceDoneButton", "debug.force_web_act1_clearance_done", _on_force_web_act1_clearance_done_pressed)
	_wire_button("ForceTime1859WeekdayButton", "debug.force_time_1859_weekday", _on_force_time_1859_weekday_pressed)
	_wire_button("TrustPreset20Button", "debug.trust_preset_20", _on_trust_preset_20_pressed)
	_wire_button("InfluencePreset20Button", "debug.influence_preset_20", _on_influence_preset_20_pressed)
	_add_teleport_buttons()
	_chain_focus()
	_refresh_npc_label()
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.npc_trait_changed.connect(_on_npc_trait_or_memory_changed)
	event_bus.npc_memory_added.connect(_on_npc_trait_or_memory_changed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_panel_toggle"):
		visible = not visible
		if visible:
			(_buttons.get_child(0) as Button).grab_focus()

func _wire_button(node_name: String, text_key: String, handler: Callable) -> void:
	var button: Button = _buttons.get_node(node_name) as Button
	button.text = ObjectLoader.get_text(text_key)
	button.pressed.connect(handler)

## Appends one teleport button per LocationService.get_location_ids() entry;
## pressing it emits EventBus.debug_teleport_requested(location_id) (Step 8).
func _add_teleport_buttons() -> void:
	var location_service: Node = get_node("/root/LocationService")
	var data_registry: Node = get_node("/root/DataRegistry")
	var prefix: String = ObjectLoader.get_text("debug.teleport_prefix")
	for location_id in location_service.get_location_ids():
		var data: Dictionary = data_registry.get_entry("locations", String(location_id))
		var display_name: String = ObjectLoader.get_text(String(data.get("name_key", location_id)))
		var button: Button = Button.new()
		button.name = "Teleport_%s_Button" % String(location_id)
		button.focus_mode = Control.FOCUS_ALL
		button.text = prefix % display_name
		button.pressed.connect(_on_teleport_pressed.bind(String(location_id)))
		_buttons.add_child(button)

func _on_teleport_pressed(location_id: String) -> void:
	get_node("/root/EventBus").debug_teleport_requested.emit(location_id)

## Chains Up/Down focus between the panel's buttons in order (skipping
## non-Button children like NpcTraitsLabel), wrapping top-to-bottom.
func _chain_focus() -> void:
	var buttons: Array = []
	for child in _buttons.get_children():
		if child is Button:
			buttons.append(child)
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)

## Saves to the optional F1 debug slot (Step 19 debug requirement: a one-click
## save without opening the real save menu).
func _on_save_slot_1_pressed() -> void:
	get_node("/root/SaveManager").save_slot(1)

## Loads the optional F1 debug slot, same pairing as _on_save_slot_1_pressed.
func _on_load_slot_1_pressed() -> void:
	get_node("/root/SaveManager").load_slot(1)

func _on_jump_hour_pressed() -> void:
	get_node("/root/GameClock").jump_hours(1)

func _on_jump_day_pressed() -> void:
	get_node("/root/GameClock").jump_days(1)

func _on_force_weekday_pressed() -> void:
	get_node("/root/GameClock").force_day_type("weekday")

func _on_force_weekend_pressed() -> void:
	get_node("/root/GameClock").force_day_type("weekend")

func _on_force_payday_pressed() -> void:
	get_node("/root/GameClock").force_day_type("payday")

func _on_clear_force_pressed() -> void:
	get_node("/root/GameClock").force_day_type("")

## Toggles the NPC activity Label3D visibility (Step 9 debug requirement) via EventBus.
func _on_toggle_npc_activity_pressed() -> void:
	_npc_activity_visible = not _npc_activity_visible
	get_node("/root/EventBus").debug_npc_activity_toggled.emit(_npc_activity_visible)

## Adds the 3 sample clues + 2 sample debts (+1 pinned connection) from
## data/debug/kuwaderno_samples.json through EffectRunner (step-11 Kuwaderno
## demo requirement, kuwaderno.md).
func _on_kuwaderno_samples_pressed() -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("debug", "kuwaderno_samples")
	var effect_runner: Node = get_node("/root/EffectRunner")
	for clue_id in data.get("clues", []):
		effect_runner.run_one({"add_clue": String(clue_id)})
	for debt_variant in data.get("debts", []):
		effect_runner.run_one({"add_debt": debt_variant})
	var state: Node = get_node("/root/GameState")
	for connection_variant in data.get("pinned_connections", []):
		state.pinned_connections.append(connection_variant)

func _on_trust_plus_pressed() -> void:
	get_node("/root/GameState").add_trust(10)

func _on_trust_minus_pressed() -> void:
	get_node("/root/GameState").add_trust(-10)

func _on_influence_plus_pressed() -> void:
	get_node("/root/GameState").add_influence(10)

func _on_influence_minus_pressed() -> void:
	get_node("/root/GameState").add_influence(-10)

## Advances to the next NPC id (wrapping) and refreshes NpcTraitsLabel (step-12
## npc-traits-memory.md debug requirement).
func _on_cycle_npc_pressed() -> void:
	var npc_ids: PackedStringArray = get_node("/root/DataRegistry").get_ids("npcs")
	if npc_ids.is_empty():
		return
	_npc_cycle_index = (_npc_cycle_index + 1) % npc_ids.size()
	_refresh_npc_label()

## Runs data/debug/lifecycle_demos.json's effects for key via EffectRunner
## (same pattern as _on_kuwaderno_samples_pressed).
func _run_lifecycle_demo(key: String) -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("debug", "lifecycle_demos")
	get_node("/root/EffectRunner").run(data.get(key, []))

## Sets the debug flag that lola_pacing's `lola_hospitalized_after_flood`
## life_event is gated on (npc-lifecycle.md demo 1).
func _on_lola_hospitalized_pressed() -> void:
	_run_lifecycle_demo("lola_hospitalized")

## Sets `lola_recovered`, returning her to "active" immediately via
## NpcLifecycle's flag_set listener (npc-lifecycle.md demo 1).
func _on_lola_recovers_pressed() -> void:
	_run_lifecycle_demo("lola_recovers")

## Sets the debug flag that kapitan_gar's `gar_scandal_breaks` life_event is
## gated on; use the Jump Day button afterwards to accumulate his
## `barangay_captain` vacancy's when_vacant_for_days (npc-lifecycle.md demo 2).
func _on_gar_scandal_pressed() -> void:
	_run_lifecycle_demo("gar_scandal")

## Sets `typhoon_landfall_done`, the flag world_rules.json's
## `new_migrants_after_typhoon` rule is gated on (npc-lifecycle.md demo 3).
func _on_debug_typhoon_pressed() -> void:
	_run_lifecycle_demo("typhoon")

## Requests an immediate NpcLifecycle daily sweep (life events/world
## rules/vacancies) without waiting for a real day_changed crossing.
func _on_run_lifecycle_tick_pressed() -> void:
	get_node("/root/EventBus").debug_lifecycle_tick_requested.emit()

## Looks up a data/debug/city_demos.json demos[] entry by id.
func _city_demo(demo_id: String) -> Dictionary:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("debug", "city_demos")
	for entry_variant in (data.get("demos", []) as Array):
		var entry: Dictionary = entry_variant
		if String(entry.get("id", "")) == demo_id:
			return entry
	return {}

## Applies one data/debug/city_demos.json demo entry's var/value via
## GameState.set_city (city-state.md Step 16 debug requirement: a one-click
## threshold crossing).
func _apply_city_demo(demo_id: String) -> void:
	var entry: Dictionary = _city_demo(demo_id)
	if entry.is_empty():
		return
	get_node("/root/GameState").set_city(String(entry.get("var", "")), float(entry.get("value", 0.0)))

func _on_flood_clogged_pressed() -> void:
	_apply_city_demo("flood_clogged")

func _on_flood_cleared_pressed() -> void:
	_apply_city_demo("flood_cleared")

func _on_cohesion_murals_pressed() -> void:
	_apply_city_demo("cohesion_murals")

func _on_housing_orange_pressed() -> void:
	_apply_city_demo("housing_orange")

## Re-seeds every city variable from data/city_state/city_state.json and
## emits city_var_changed for each, even if unchanged (GameState.set_city's
## dedupe would otherwise skip a no-op reset), so the HUD/world visuals
## refresh immediately.
func _on_city_reset_pressed() -> void:
	var state: Node = get_node("/root/GameState")
	state.seed_city_from_data()
	var event_bus: Node = get_node("/root/EventBus")
	for var_id in state.city.keys():
		event_bus.city_var_changed.emit(String(var_id), float(state.city[var_id]))

## Starts the Step 17 demo rumor (RumorSystem, which ticks its reach up on
## every EventBus.hour_changed and auto-believes it at reach 1.0).
func _on_start_barker_rumor_pressed() -> void:
	get_node("/root/RumorSystem").start_rumor("rumor_barker_knows_all_routes")

## Corrects the Step 17 demo rumor, stopping its further spread/belief
## (data/rumors/rumor_barker_knows_all_routes.json's can_be_corrected_by).
func _on_correct_barker_rumor_pressed() -> void:
	get_node("/root/RumorSystem").correct("rumor_barker_knows_all_routes", "correction_ben_denies_barker_rumor")

## Forces weekday and jumps the clock to exactly 15:00 (wrapping to the next
## day if already past 15:00), a convenient fixed time for demoing schedules/rumors.
func _on_force_time_1500_weekday_pressed() -> void:
	var clock: Node = get_node("/root/GameClock")
	clock.force_day_type("weekday")
	var diff: int = (900 - int(clock.get_minute_of_day()) + 1440) % 1440
	if diff > 0:
		clock.advance_minutes(diff)

## Looks up a data/debug/event_demos.json entry by key.
func _event_demo(key: String) -> Array:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("debug", "event_demos")
	return data.get(key, [])

## Force-completes `web_act1_clearance` (Step 18 debug requirement: skip
## straight to the barangay_meeting trigger's quest condition).
func _on_force_web_act1_clearance_done_pressed() -> void:
	get_node("/root/EffectRunner").run(_event_demo("force_web_act1_clearance_done"))

## Forces weekday and jumps the clock to exactly 18:59 (wrapping to the next
## day if already past 18:59), one minute before barangay_meeting's 19:00 convene time.
func _on_force_time_1859_weekday_pressed() -> void:
	var clock: Node = get_node("/root/GameClock")
	clock.force_day_type("weekday")
	var diff: int = (1139 - int(clock.get_minute_of_day()) + 1440) % 1440
	if diff > 0:
		clock.advance_minutes(diff)

## Sets Community Trust to a preset high enough to pass barangay_meeting's
## community_resists outcome threshold (trust_gte 20).
func _on_trust_preset_20_pressed() -> void:
	get_node("/root/EffectRunner").run(_event_demo("trust_preset_20"))

## Sets Influence to a preset high enough to pass barangay_meeting's
## deal_brokered outcome threshold (influence_gte 20).
func _on_influence_preset_20_pressed() -> void:
	get_node("/root/EffectRunner").run(_event_demo("influence_preset_20"))

## Refreshes on any trait/memory change, in case it affects the currently shown NPC.
func _on_npc_trait_or_memory_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_refresh_npc_label()

## Rewrites NpcTraitsLabel's text with the currently selected NPC's id, traits,
## active modifiers and memories (tag/day/weight/public).
func _refresh_npc_label() -> void:
	var label: Label = _buttons.get_node("NpcTraitsLabel") as Label
	var npc_ids: PackedStringArray = get_node("/root/DataRegistry").get_ids("npcs")
	if npc_ids.is_empty():
		label.text = ""
		return
	_npc_cycle_index = _npc_cycle_index % npc_ids.size()
	var npc_id: String = String(npc_ids[_npc_cycle_index])
	var state: Node = get_node("/root/GameState")
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("NPC: %s" % npc_id)
	var trait_lines: PackedStringArray = PackedStringArray()
	for trait_id_variant in (npc_data.get("traits", {}) as Dictionary).keys():
		var trait_id: String = String(trait_id_variant)
		trait_lines.append("%s=%.2f" % [trait_id, state.get_trait(npc_id, trait_id)])
	lines.append("Traits: %s" % ", ".join(trait_lines))
	lines.append("Modifiers: %s" % ", ".join(state.get_active_modifiers(npc_id)))
	var memory_lines: PackedStringArray = PackedStringArray()
	for memory_variant in state.get_memories(npc_id):
		var memory: Dictionary = memory_variant
		memory_lines.append("%s(day=%s,w=%.2f,public=%s)" % [memory.get("tag", ""), memory.get("day", 0), float(memory.get("weight", 0.0)), memory.get("public", false)])
	lines.append("Memories: %s" % ", ".join(memory_lines))
	label.text = "\n".join(lines)
