class_name TraitRules
extends RefCounted
## Pure, static trait/memory math. No state, no autoload access — GameState
## (scripts/core/game_state.gd) holds the state and calls into this
## (data_templates.md section 4; npc-traits-memory.md).

## Returns the ids of every modifier active for traits (npc -> {trait: value}),
## per rules["effects"] (traits.json shape): each entry with traits[entry.trait]
## >= entry.gte contributes its modifiers.
static func active_modifiers(traits: Dictionary, rules: Dictionary) -> PackedStringArray:
	var modifiers: PackedStringArray = PackedStringArray()
	for effect_variant in rules.get("effects", []):
		var effect: Dictionary = effect_variant
		var trait_id: String = String(effect.get("trait", ""))
		var threshold: float = float(effect.get("gte", 0.0))
		if float(traits.get(trait_id, 0.0)) >= threshold:
			for modifier in effect.get("modifiers", []):
				modifiers.append(String(modifier))
	return modifiers

## Returns a new memories Array (data_templates.md section 4 shape: {tag, day,
## weight, public}) with each entry's weight reduced by days * decay_per_week/7
## (private or public rate from memory_rules), and entries at or below
## memory_rules["min_weight"] removed.
static func decay_memories(memories: Array, days: int, memory_rules: Dictionary) -> Array:
	var decay_per_week: Dictionary = memory_rules.get("decay_per_week", {})
	var private_rate: float = float(decay_per_week.get("private", 0.0))
	var public_rate: float = float(decay_per_week.get("public", 0.0))
	var min_weight: float = float(memory_rules.get("min_weight", 0.0))
	var result: Array = []
	for memory_variant in memories:
		var memory: Dictionary = (memory_variant as Dictionary).duplicate(true)
		var is_public: bool = bool(memory.get("public", false))
		var rate: float = public_rate if is_public else private_rate
		var new_weight: float = float(memory.get("weight", 0.0)) - (rate / 7.0) * days
		if new_weight <= min_weight:
			continue
		memory["weight"] = new_weight
		result.append(memory)
	return result
