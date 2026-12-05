class_name ModifierLookup
extends RefCounted
## Pure static helpers that query GameState stats/perks to return live modifier
## values (data_templates.md section 18.1 effects, 18.3 perk effects).
## Callers supply the GameState node so this stays testable.

## Returns the multiplicative decay modifier from Tibay stat.
## 1.0 = no reduction; lower = slower decay.
## Formula: 1.0 - (tibay * tibay_decay_reduction_per_point) from stats.json.
static func needs_decay_multiplier(game_state: Node) -> float:
	var tibay: int = game_state.get_stat("tibay")
	# Read reduction rate from data/stats/stats.json Tibay effects.
	var reduction: float = _get_tibay_reduction_rate()
	return clampf(1.0 - float(tibay) * reduction, 0.0, 1.0)

## Returns the additive XP bonus fraction from the Talino stat.
## Formula: talino * talino_bonus_per_point from stats.json.
static func xp_talino_bonus(game_state: Node) -> float:
	var talino: int = game_state.get_stat("talino")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		return float(talino) * SkillMath.TALINO_BONUS_PER_POINT
	var data: Dictionary = registry.get_entry("stats", "stats")
	var bonus_per_point: float = SkillMath.TALINO_BONUS_PER_POINT
	for stat_def_variant in (data.get("stats", []) as Array):
		var stat_def: Dictionary = stat_def_variant
		if String(stat_def.get("id", "")) == "talino":
			for effect_variant in (stat_def.get("effects", []) as Array):
				var effect: Dictionary = effect_variant
				if effect.has("skill_xp_multiplier_per_point"):
					bonus_per_point = float(effect["skill_xp_multiplier_per_point"])
	return float(talino) * bonus_per_point

## Returns the effects Dictionary of perk_id if game_state owns it, or {}.
static func active_perk_effects(game_state: Node, perk_id: String) -> Dictionary:
	if not (game_state.perks as Array).has(perk_id):
		return {}
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		return {}
	var perk_data: Dictionary = registry.get_entry("skills", perk_id)
	if perk_data.is_empty():
		return {}
	# Return the effects array flattened into a Dictionary keyed by effect type.
	var result: Dictionary = {}
	for effect_variant in (perk_data.get("effects", []) as Array):
		var effect: Dictionary = effect_variant
		for key in effect.keys():
			result[key] = effect[key]
	return result

## Returns the gutom decay reduction amount granted by any active perk, or 0.0.
static func perk_gutom_decay_reduction(game_state: Node) -> float:
	var reduction: float = 0.0
	for perk_id_variant in (game_state.perks as Array):
		var effects: Dictionary = active_perk_effects(game_state, String(perk_id_variant))
		var ndr: Variant = effects.get("needs_decay_reduction")
		if ndr is Dictionary:
			if String((ndr as Dictionary).get("need", "")) == "gutom":
				reduction += float((ndr as Dictionary).get("amount", 0.0))
	return reduction

## Reads the Tibay needs_decay_reduction_per_point rate from stats.json,
## defaulting to 0.02 if unavailable.
static func _get_tibay_reduction_rate() -> float:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		return 0.02
	var data: Dictionary = registry.get_entry("stats", "stats")
	for stat_def_variant in (data.get("stats", []) as Array):
		var stat_def: Dictionary = stat_def_variant
		if String(stat_def.get("id", "")) == "tibay":
			for effect_variant in (stat_def.get("effects", []) as Array):
				var effect: Dictionary = effect_variant
				if effect.has("needs_decay_reduction_per_point"):
					return float(effect["needs_decay_reduction_per_point"])
	return 0.02
