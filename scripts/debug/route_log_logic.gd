class_name RouteLogLogic
extends RefCounted
## Pure entry-building helper for RouteLog (scripts/debug/route_log.gd): no
## autoload/scene-tree access, safe to unit test directly.

## Builds one route_log.jsonl line's Dictionary (Step 20 plan: "{day, time,
## web, node, route_type, state}"), for a quest_node whose state just changed.
static func entry_for(node_id: String, state: String, node_data: Dictionary, web_id: String, day: int, time: String) -> Dictionary:
	return {
		"day": day,
		"time": time,
		"web": web_id,
		"node": node_id,
		"route_type": String(node_data.get("route_type", "")),
		"state": state,
	}
