extends GutTest
## NpcLifecycleAutoload: until_flag return, world-rule cooldown/once,
## spawn_npc/double-spawn no-op, vacancy fill gating, and the three
## demonstration flows end to end (step-15 plan task 1-10).

var _state: Node
var _clock: Node
var _event_bus: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_clock = get_node("/root/GameClock")
	_event_bus = get_node("/root/EventBus")
	_state.reset()
	_clock.total_minutes = 0

func after_each() -> void:
	_state.reset()

func test_until_flag_return_runs_return_effects_exactly_once() -> void:
	_state.set_npc_state("lola_pacing", "hidden", "lola_recovered", [
		{"trait_delta": {"npc": "lola_pacing", "trait": "afraid", "amount": 0.2}},
	])
	_state.set_flag("lola_recovered")
	assert_eq(_state.get_npc_state("lola_pacing"), "active")
	assert_almost_eq(_state.get_trait("lola_pacing", "afraid"), 0.5, 0.001)
	_state.set_flag("lola_recovered", false)
	_state.set_flag("lola_recovered", true)
	assert_almost_eq(_state.get_trait("lola_pacing", "afraid"), 0.5, 0.001)

func test_until_flag_sweep_on_day_changed_catches_a_flag_already_set() -> void:
	_state.flags["lola_recovered"] = true # set directly, bypassing flag_set's immediate-return path
	_state.set_npc_state("lola_pacing", "hidden", "lola_recovered")
	_clock.jump_days(1)
	assert_eq(_state.get_npc_state("lola_pacing"), "active")

func test_spawn_npc_adds_to_spawned_npcs_and_becomes_active() -> void:
	_state.spawn_npc("migrant_family_a")
	assert_true(_state.is_spawned("migrant_family_a"))
	assert_eq(_state.get_npc_state("migrant_family_a"), "active")

func test_double_spawn_is_a_noop() -> void:
	_state.spawn_npc("migrant_family_a")
	_state.spawn_npc("migrant_family_a")
	assert_eq(_state.spawned_npcs.count("migrant_family_a"), 1)

func test_lola_demo_hospitalized_then_recovers_end_to_end() -> void:
	_state.set_flag("debug_lola_hospitalized")
	_clock.jump_days(1)
	assert_eq(_state.get_npc_state("lola_pacing"), "hidden")
	_state.set_flag("lola_recovered")
	assert_eq(_state.get_npc_state("lola_pacing"), "active")
	assert_almost_eq(_state.get_trait("lola_pacing", "afraid"), 0.5, 0.001)

func test_gar_scandal_demo_vanishes_then_replaced_after_vacancy_days() -> void:
	_state.set_flag("gar_scandal")
	_clock.jump_days(1) # life event fires this tick: gar -> gone, vacancy_days becomes 1 same tick
	assert_eq(_state.get_npc_state("kapitan_gar"), "gone")
	assert_false(_state.is_spawned("kapitan_replacement_a"))
	_clock.jump_days(1) # vacancy_days 2
	assert_false(_state.is_spawned("kapitan_replacement_a"))
	_clock.jump_days(1) # vacancy_days 3 == when_vacant_for_days: fills
	assert_eq(_state.get_npc_state("kapitan_replacement_a"), "active")
	assert_eq(String(_state.filled_vacancies.get("barangay_captain", "")), "kapitan_replacement_a")

func test_vacancy_does_not_fill_before_when_vacant_for_days() -> void:
	_state.set_npc_state("kapitan_gar", "gone")
	_clock.jump_days(1)
	_clock.jump_days(1)
	assert_false(_state.is_spawned("kapitan_replacement_a"))

func test_vacancy_only_fills_when_select_by_passes() -> void:
	var vacancies_data: Dictionary = get_node("/root/DataRegistry").get_entry("rules", "vacancies")
	(vacancies_data["roles"]["barangay_captain"] as Dictionary)["select_by"] = {"flag": "captain_search_done"}
	_state.set_npc_state("kapitan_gar", "gone")
	for _i in range(3):
		_clock.jump_days(1)
	assert_false(_state.is_spawned("kapitan_replacement_a"))
	_state.set_flag("captain_search_done")
	_clock.jump_days(1)
	assert_true(_state.is_spawned("kapitan_replacement_a"))

func test_typhoon_demo_spawns_both_migrant_families_once() -> void:
	_state.set_flag("typhoon_landfall_done")
	_clock.jump_days(1)
	assert_true(_state.is_spawned("migrant_family_a"))
	assert_true(_state.is_spawned("migrant_family_b"))

func test_once_world_rule_never_refires_even_after_spawned_npcs_reset() -> void:
	_state.set_flag("typhoon_landfall_done")
	_clock.jump_days(1)
	assert_true(_state.world_rules_fired.has("new_migrants_after_typhoon"))
	_state.spawned_npcs = [] # simulate a state restore that lost spawned_npcs but kept world_rules_fired
	_clock.jump_days(1)
	assert_false(_state.is_spawned("migrant_family_a"))

func test_debug_lifecycle_tick_requested_runs_the_sweep_without_a_day_change() -> void:
	_state.set_flag("typhoon_landfall_done")
	_event_bus.debug_lifecycle_tick_requested.emit()
	assert_true(_state.is_spawned("migrant_family_a"))

func test_npc_becoming_non_active_emits_absence_bark_from_same_district_npc() -> void:
	watch_signals(_event_bus)
	_state.set_npc_state("kapitan_gar", "gone")
	assert_signal_emitted(_event_bus, "npc_bark")
	var params: Array = get_signal_parameters(_event_bus, "npc_bark", 0)
	assert_eq(String(params[1]), "bark.gar.absence")
	assert_ne(String(params[0]), "kapitan_gar")
