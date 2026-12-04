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

## Checks a web (data_templates.md section 5) against its nodes' route_types/
## requires (Decision 8, docs/wiki/plans/step-13.md): the equal-weight rule is
## approximated as 2+ distinct route_type values among `nodes`, plus at least
## one node with an empty (or missing) requires. Returns plain-text warnings
## (not errors — callers decide whether to fail a build on them).
static func web_route_warnings(web: Dictionary, nodes: Array) -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	var route_types: Dictionary = {}
	var has_no_requirement: bool = false
	for node_variant in nodes:
		var node: Dictionary = node_variant
		var route_type: String = String(node.get("route_type", ""))
		if not route_type.is_empty():
			route_types[route_type] = true
		var requires: Variant = node.get("requires")
		if requires == null or (requires is Dictionary and (requires as Dictionary).is_empty()):
			has_no_requirement = true
	var web_id: String = String(web.get("id", ""))
	var goal: String = String(web.get("goal", ""))
	if route_types.size() < 2:
		warnings.append("web '%s': goal '%s' is reachable by only %d distinct route_type(s), need 2+" % [web_id, goal, route_types.size()])
	if not has_no_requirement:
		warnings.append("web '%s': goal '%s' has no route with an empty requires" % [web_id, goal])
	return warnings
