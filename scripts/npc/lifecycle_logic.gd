class_name LifecycleLogic
extends RefCounted
## Pure, static lifecycle math (data_templates.md section 13). No state, no
## autoload access — NpcLifecycle (scripts/npc/npc_lifecycle.gd) holds the
## state and calls into this, same pattern as QuestLogic/SideQuestLogic.

## Returns whether a world rule (data/rules/world_rules.json `rules[]` entry)
## is allowed to fire today, before its `when` condition is even checked:
## false if `once` and it already fired once (last_fired_day != null), or if
## `cooldown_days` hasn't elapsed since last_fired_day. last_fired_day is
## null (never fired) or the day index it last fired.
static func rule_ready(rule: Dictionary, last_fired_day: Variant, today: int) -> bool:
	if last_fired_day == null:
		return true
	if bool(rule.get("once", false)):
		return false
	var cooldown: int = int(rule.get("cooldown_days", 0))
	return today - int(last_fired_day) >= cooldown

## Returns the first id in fill_from not already in spawned_npcs and not
## already active (per is_active, injected so this stays pure), or "" if none
## qualify (data_templates.md section 13 vacancy `fill_from`; placeholder
## ranking — ties go to fill_from's order, docs/wiki/plans/step-15.md).
static func vacancy_candidate(fill_from: Array, spawned_npcs: Array, is_active: Callable) -> String:
	for id_variant in fill_from:
		var id: String = String(id_variant)
		if spawned_npcs.has(id):
			continue
		if is_active.call(id):
			continue
		return id
	return ""
