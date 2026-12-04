class_name NpcLifecycleAutoload
extends Node
## Autoload (registered after QuestRunner in project.godot [autoload]). Owns
## the daily NPC-lifecycle sweep (data_templates.md section 13): per-NPC
## `life_events`, global `world_rules`, and the vacancy-fill system, plus the
## `until_flag` return of a hidden/gone NPC to "active". Pure math lives in
## LifecycleLogic; GameState only stores the raw npc_states/world_rules_fired/
## life_events_fired/vacancy_days/filled_vacancies data (scripts/core/game_state.gd).

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.flag_set.connect(_on_flag_set)
	event_bus.day_changed.connect(_on_day_changed)
	event_bus.debug_lifecycle_tick_requested.connect(_on_debug_tick_requested)
	event_bus.npc_state_changed.connect(_on_npc_state_changed)

## Handler for EventBus.flag_set: when a flag is set true, returns to
## "active" (running return_effects once) every NPC whose pending
## `until_flag` matches it (data_templates.md section 2 `set_npc_state`
## until_flag; Decision 3, docs/wiki/plans/step-15.md: immediate on flag-set).
func _on_flag_set(flag_id: String, value: bool) -> void:
	if not value:
		return
	_return_npcs_for_flag(flag_id)

## Handler for EventBus.day_changed: runs the full daily sweep.
func _on_day_changed(_day_index: int) -> void:
	_run_daily_rules()

## Handler for EventBus.debug_lifecycle_tick_requested (DebugPanel's "Run
## daily rules now" button): runs the same daily sweep on demand, without
## waiting for a real day_changed crossing.
func _on_debug_tick_requested() -> void:
	_run_daily_rules()

## Runs every part of the daily lifecycle sweep, in order: a flag sweep (for
## until_flags already set before this autoload existed/loaded a save), life
## events, world rules, then vacancies.
func _run_daily_rules() -> void:
	_sweep_until_flags()
	_run_life_events()
	_run_world_rules()
	_update_vacancies()

## Re-checks every NPC's pending until_flag against GameState.has_flag
## (covers a flag already set when a save loads, Decision 3, docs/wiki/plans/step-15.md).
func _sweep_until_flags() -> void:
	var state_node: Node = get_node("/root/GameState")
	for npc_id_variant in state_node.npc_states.keys().duplicate():
		var npc_id: String = String(npc_id_variant)
		var entry: Dictionary = state_node.npc_states[npc_id]
		var until_flag: String = String(entry.get("until_flag", ""))
		if not until_flag.is_empty() and state_node.has_flag(until_flag):
			_return_npc(npc_id, entry)

## Returns every NPC whose pending until_flag matches flag_id to "active".
func _return_npcs_for_flag(flag_id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	for npc_id_variant in state_node.npc_states.keys().duplicate():
		var npc_id: String = String(npc_id_variant)
		var entry: Dictionary = state_node.npc_states[npc_id]
		if String(entry.get("until_flag", "")) == flag_id:
			_return_npc(npc_id, entry)

## Sets npc_id back to "active" and runs entry's return_effects exactly once
## (the set_npc_state call below clears until_flag/return_effects, so a
## second sweep for the same flag is a no-op).
func _return_npc(npc_id: String, entry: Dictionary) -> void:
	var return_effects: Array = entry.get("return_effects", [])
	get_node("/root/GameState").set_npc_state(npc_id, "active")
	get_node("/root/EffectRunner").run(return_effects)

## Fires every loaded NPC's life_events[] entry whose `when` now passes and
## hasn't already fired (GameState.life_events_fired, keyed "<npc>:<event>";
## placeholder: once-only, docs/wiki/plans/step-15.md).
func _run_life_events() -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	for npc_id_variant in registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		var npc_data: Dictionary = registry.get_entry("npcs", npc_id)
		for event_variant in npc_data.get("life_events", []):
			var event: Dictionary = event_variant
			var event_id: String = String(event.get("id", ""))
			var key: String = "%s:%s" % [npc_id, event_id]
			if state_node.life_events_fired.has(key):
				continue
			if not evaluator.evaluate(event.get("when")):
				continue
			state_node.life_events_fired[key] = true
			_fire_life_event(event)

## Runs a life event's effects, then (if it declares return_effects) attaches
## them to the npc_states entry of whichever NPC its effects set_npc_state'd
## with an until_flag, so NpcLifecycle._return_npc runs them later exactly once.
func _fire_life_event(event: Dictionary) -> void:
	var effects: Array = event.get("effects", [])
	get_node("/root/EffectRunner").run(effects)
	var return_effects: Array = event.get("return_effects", [])
	if return_effects.is_empty():
		return
	var state_node: Node = get_node("/root/GameState")
	for effect_variant in effects:
		var effect: Dictionary = effect_variant
		if effect.is_empty() or String(effect.keys()[0]) != "set_npc_state":
			continue
		var payload: Dictionary = effect["set_npc_state"]
		var until_flag: String = String(payload.get("until_flag", ""))
		if until_flag.is_empty():
			continue
		var target_npc: String = String(payload.get("npc", ""))
		var entry: Dictionary = state_node.get_npc_state_entry(target_npc)
		entry["return_effects"] = return_effects
		state_node.npc_states[target_npc] = entry

## Evaluates data/rules/world_rules.json's rules[] (data_templates.md section
## 13): skips any not LifecycleLogic.rule_ready (once already fired, or
## cooldown_days not elapsed), runs effects and records today on a pass.
func _run_world_rules() -> void:
	var rules_data: Dictionary = get_node("/root/DataRegistry").get_entry("rules", "world_rules")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var state_node: Node = get_node("/root/GameState")
	var today: int = get_node("/root/GameClock").get_day_index()
	for rule_variant in rules_data.get("rules", []):
		var rule: Dictionary = rule_variant
		var rule_id: String = String(rule.get("id", ""))
		var last_fired_day: Variant = state_node.world_rules_fired.get(rule_id, null)
		if not LifecycleLogic.rule_ready(rule, last_fired_day, today):
			continue
		if not evaluator.evaluate(rule.get("when")):
			continue
		get_node("/root/EffectRunner").run(rule.get("effects", []))
		state_node.world_rules_fired[rule_id] = today

## Evaluates data/rules/vacancies.json's roles (data_templates.md section 13):
## tracks consecutive non-active days for each role's current holder, and
## once a role has been vacant for when_vacant_for_days (and select_by
## passes), spawns the first qualifying LifecycleLogic.vacancy_candidate.
func _update_vacancies() -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	var vacancies_data: Dictionary = registry.get_entry("rules", "vacancies")
	var roles: Dictionary = vacancies_data.get("roles", {})
	for role_id_variant in roles.keys():
		var role_id: String = String(role_id_variant)
		if state_node.filled_vacancies.has(role_id):
			continue
		var role: Dictionary = roles[role_id_variant]
		var holder_id: String = _vacancy_role_holder(role_id)
		if holder_id.is_empty() or state_node.get_npc_state(holder_id) == "active":
			state_node.vacancy_days[role_id] = 0
			continue
		var days: int = int(state_node.vacancy_days.get(role_id, 0)) + 1
		state_node.vacancy_days[role_id] = days
		if days < int(role.get("when_vacant_for_days", 0)):
			continue
		if not evaluator.evaluate(role.get("select_by")):
			continue
		var is_active: Callable = func(id: String) -> bool: return state_node.get_npc_state(id) == "active"
		var candidate: String = LifecycleLogic.vacancy_candidate(role.get("fill_from", []), state_node.spawned_npcs, is_active)
		if candidate.is_empty():
			continue
		state_node.spawn_npc(candidate)
		state_node.filled_vacancies[role_id] = candidate

## Returns the npc id whose data declares `vacancy_role` == role_id ("" if none).
func _vacancy_role_holder(role_id: String) -> String:
	var registry: Node = get_node("/root/DataRegistry")
	for npc_id_variant in registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if String(registry.get_entry("npcs", npc_id).get("vacancy_role", "")) == role_id:
			return npc_id
	return ""

## Handler for EventBus.npc_state_changed: when an NPC becomes non-active,
## acknowledges its absence with a bark from a same-district active NPC
## (Decision 8, docs/wiki/plans/step-15.md: smallest of the design's
## suggested mechanisms), using the absent NPC's optional `absence_bark_key`.
func _on_npc_state_changed(npc_id: String, state: String) -> void:
	if state == "active":
		return
	_acknowledge_absence(npc_id)

## Emits EventBus.npc_bark(speaker, bark_key) from a same-district active NPC,
## if npc_id's data declares an `absence_bark_key` and such a speaker exists.
func _acknowledge_absence(npc_id: String) -> void:
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	var bark_key: String = String(npc_data.get("absence_bark_key", ""))
	if bark_key.is_empty():
		return
	var speaker_id: String = _pick_same_district_active_npc(npc_id)
	if speaker_id.is_empty():
		return
	get_node("/root/EventBus").npc_bark.emit(speaker_id, bark_key)

## Returns the first other NPC in npc_id's district that is currently
## "active" ("" if npc_id has no district or none qualify).
func _pick_same_district_active_npc(npc_id: String) -> String:
	var director: Node = get_node("/root/NpcDirector")
	var district_id: String = director.npc_district(npc_id)
	if district_id.is_empty():
		return ""
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	for candidate_variant in registry.get_ids("npcs"):
		var candidate_id: String = String(candidate_variant)
		if candidate_id == npc_id:
			continue
		if director.npc_district(candidate_id) != district_id:
			continue
		if state_node.get_npc_state(candidate_id) == "active":
			return candidate_id
	return ""
