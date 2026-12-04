class_name DiscoveryLogic
extends RefCounted
## Pure, static discoverable-NPC math (data_templates.md section 3.1). No
## state, no autoload access — NpcDirector (scripts/npc/npc_director.gd) holds
## the state and calls into this with an injected `matcher` Callable
## (ConditionEvaluator.evaluate in production), same pattern as QuestLogic.

## Returns whether a hidden NPC's `discovery` field (data_templates.md section
## 3.1: `{hints, appear_when, locations, reveal_effect}`) should reveal it now
## the player has entered current_location_id: current_location_id must be one
## of `discovery.locations`, and `discovery.appear_when` must pass (matcher).
## False if npc_data has no `discovery` field at all.
static func should_reveal(npc_data: Dictionary, current_location_id: String, matcher: Callable) -> bool:
	var discovery: Variant = npc_data.get("discovery")
	if not (discovery is Dictionary):
		return false
	var locations: Array = (discovery as Dictionary).get("locations", [])
	if not locations.has(current_location_id):
		return false
	return matcher.call((discovery as Dictionary).get("appear_when"))
