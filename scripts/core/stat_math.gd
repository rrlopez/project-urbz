class_name StatMath
extends RefCounted
## Pure, static math for stat creation and Growth Point spending
## (data_templates.md section 18.1). No state, no I/O.

## Returns the initial stats Dictionary for a new game: each stat = baseline +
## trait_bonus (for the trait that maps to a stat) + free_points_spent[stat_id].
## baseline, trait_bonus and stat ranges come from data/stats/stats.json via
## DataRegistry. Clamps each stat to [min, max]. Logs and skips unknown traits.
static func apply_creation(trait_id: String, free_points_spent: Dictionary) -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		push_warning("[StatMath] apply_creation: DataRegistry not available")
		return {}
	var data: Dictionary = registry.get_entry("stats", "stats")
	var baseline: int = int((data.get("creation", {}) as Dictionary).get("baseline", 2))
	var trait_bonus: int = int((data.get("creation", {}) as Dictionary).get("trait_bonus", 2))
	var stat_min: int = int(data.get("min", 1))
	var stat_max: int = int(data.get("max", 10))
	var trait_to_stat: Dictionary = data.get("trait_to_stat", {})
	var bonus_stat: String = String(trait_to_stat.get(trait_id, ""))
	if not trait_id.is_empty() and bonus_stat.is_empty():
		push_error("[StatMath] apply_creation: unknown trait_id '%s'" % trait_id)
	var result: Dictionary = {}
	for stat_variant in (data.get("stats", []) as Array):
		var stat_def: Dictionary = stat_variant
		var stat_id: String = String(stat_def.get("id", ""))
		if stat_id.is_empty():
			continue
		var value: int = baseline
		if stat_id == bonus_stat:
			value += trait_bonus
		value += int((free_points_spent as Dictionary).get(stat_id, 0))
		result[stat_id] = clampi(value, stat_min, stat_max)
	return result

## Returns true if stat_value is below the max (Growth Point may be spent).
static func can_spend_gp(stat_value: int) -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		return stat_value < 10
	var data: Dictionary = registry.get_entry("stats", "stats")
	var stat_max: int = int(data.get("max", 10))
	return stat_value < stat_max
