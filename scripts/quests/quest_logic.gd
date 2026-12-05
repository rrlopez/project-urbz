class_name QuestLogic
extends RefCounted
## Pure, static quest math. No state, no autoload access — QuestRunner
## (scripts/quests/quest_runner.gd) holds the state and calls into this, same
## pattern as TraitRules/DialogueLogic/KuwadernoFormat (data_templates.md
## section 5; quests-webs.md).

## Objective types QuestRunner actually drives (matches quest_runner.gd's
## event dispatch); kept here too so pure tests don't need the autoload.
const SUPPORTED_OBJECTIVE_TYPES: PackedStringArray = [
	"go_to", "talk_to", "have_item", "choice", "use_object", "wait_until",
]

## Returns whether `event` (a Dictionary tagged by "type", built by
## QuestRunner from a live signal or a polled state check) satisfies `obj`
## (one objectives[] entry, data_templates.md section 5). Types: go_to
## (event.location == obj.location), talk_to (event.npc == obj.npc),
## use_object (event.object_id == obj.object_id, and event.action_id ==
## obj.action_id when obj.action_id is set), choice (event.choice_id is one of
## obj.options), have_item (event.count >= obj.qty, default 1), wait_until
## (event.day - event.start_day >= obj.days). Unknown/mismatched type: false.
static func objective_met(obj: Dictionary, event: Dictionary) -> bool:
	var obj_type: String = String(obj.get("type", ""))
	if obj_type.is_empty() or obj_type != String(event.get("type", "")):
		return false
	match obj_type:
		"go_to":
			return String(event.get("location", "")) == String(obj.get("location", ""))
		"talk_to":
			return String(event.get("npc", "")) == String(obj.get("npc", ""))
		"use_object":
			if String(event.get("object_id", "")) != String(obj.get("object_id", "")):
				return false
			var action_id: String = String(obj.get("action_id", ""))
			return action_id.is_empty() or action_id == String(event.get("action_id", ""))
		"choice":
			var options: Array = obj.get("options", [])
			return options.has(String(event.get("choice_id", "")))
		"have_item":
			return int(event.get("count", 0)) >= int(obj.get("qty", 1))
		"wait_until":
			return int(event.get("day", 0)) - int(event.get("start_day", 0)) >= int(obj.get("days", 1))
		_:
			return false

## Pure quest/node state transition helper (locked/available/active/done/failed,
## data_templates.md section 1). `trigger` is one of "requires_met" (locked ->
## available), "activate" (locked/available -> active), "complete" (active ->
## done), "fail" (locked/available/active -> failed). No-ops (returns current)
## for any other combination.
static func next_state(current: String, trigger: String) -> String:
	match trigger:
		"requires_met":
			return "available" if current == "locked" else current
		"activate":
			return "active" if (current == "locked" or current == "available") else current
		"complete":
			return "done" if current == "active" else current
		"fail":
			return "failed" if (current == "locked" or current == "available" or current == "active") else current
		_:
			return current

## Returns whether a node timer (data_templates.md section 5: {id, days,
## on_expire}) has expired: true once `today - start_day >= timer.days`.
static func timer_expired(timer: Dictionary, start_day: int, today: int) -> bool:
	return today - start_day >= int(timer.get("days", 0))

## Checks a web (data_templates.md section 5) against its nodes' requires/check
## conditions (Step 21a: real route rule). For each goal the web represents:
## ≥2 routes must use *distinct* skill or stat ids (from check/skill_gte/stat_gte
## in `requires`), and ≥1 route must have no skill/stat requirement (the
## free/relationship route). Returns plain-text warnings; callers decide severity.
static func web_route_warnings(web: Dictionary, nodes: Array) -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	var distinct_skill_stats: Dictionary = {}
	var has_no_skill_stat_requirement: bool = false
	for node_variant in nodes:
		var node: Dictionary = node_variant
		var requires: Variant = node.get("requires")
		var ids: PackedStringArray = _extract_skill_stat_ids(requires)
		if ids.is_empty():
			has_no_skill_stat_requirement = true
		else:
			for id_variant in ids:
				distinct_skill_stats[String(id_variant)] = true
	var web_id: String = String(web.get("id", ""))
	var goal: String = String(web.get("goal", ""))
	if distinct_skill_stats.size() < 2:
		warnings.append("web '%s': goal '%s' has only %d distinct skill/stat route(s), need 2+" % [web_id, goal, distinct_skill_stats.size()])
	if not has_no_skill_stat_requirement:
		warnings.append("web '%s': goal '%s' has no route with no skill/stat requirement" % [web_id, goal])
	return warnings

## Recursively extracts skill/stat ids from check/skill_gte/stat_gte conditions
## in a requires block. Returns a PackedStringArray of "<kind>:<id>" strings.
static func _extract_skill_stat_ids(requires: Variant) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	if requires == null:
		return ids
	if requires is Array:
		for entry_variant in (requires as Array):
			ids.append_array(_extract_skill_stat_ids(entry_variant))
		return ids
	if not (requires is Dictionary):
		return ids
	var d: Dictionary = requires as Dictionary
	for key_variant in d.keys():
		var key: String = String(key_variant)
		match key:
			"all", "any", "not":
				ids.append_array(_extract_skill_stat_ids(d[key]))
			"check":
				var check: Dictionary = d[key] as Dictionary
				var skill_id: String = String(check.get("skill", ""))
				var stat_id: String = String(check.get("stat", ""))
				if not skill_id.is_empty():
					ids.append("skill:" + skill_id)
				if not stat_id.is_empty():
					ids.append("stat:" + stat_id)
			"skill_gte", "skill_lte":
				var inner: Dictionary = d[key] as Dictionary
				var skill_id: String = String(inner.get("skill", ""))
				if not skill_id.is_empty():
					ids.append("skill:" + skill_id)
			"stat_gte", "stat_lte":
				var inner: Dictionary = d[key] as Dictionary
				var stat_id: String = String(inner.get("stat", ""))
				if not stat_id.is_empty():
					ids.append("stat:" + stat_id)
	return ids
