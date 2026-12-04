class_name EffectRunnerAutoload
extends Node
## Autoload. Runs the shared effect language (data templates section 2,
## extended by 18.4): an ordered Array of single-key effect Dictionaries.
## Effects for systems not built yet are stubbed (printed + EventBus.effect_stubbed)
## instead of erroring, so content can reference them before the system exists.

## Effect keys from sections 2/18.4 with no backing system yet; stubbed, never error.
const STUBBED_KEYS: PackedStringArray = [
	"relationship_delta",
	"set_npc_state", "move_npc_home", "spawn_npc", "add_schedule_override", "start_rumor",
	"play_event", "unlock_district", "unlock_service", "add_skill_xp", "add_stat",
	"set_skill_level", "add_growth_points", "add_perk", "start_job", "promote_job",
	"quit_job", "fire_from_job", "add_job_performance", "add_title", "add_pesos",
]

## Runs every effect in effects, in order.
func run(effects: Array) -> void:
	for effect_variant in effects:
		run_one(effect_variant as Dictionary)

## Runs a single single-key effect Dictionary (e.g. {"set_flag": "x"}).
func run_one(effect: Dictionary) -> void:
	if effect.is_empty():
		return
	var key: String = String(effect.keys()[0])
	var payload: Variant = effect[key]
	match key:
		"set_flag":
			get_node("/root/GameState").set_flag(String(payload))
		"add_trust":
			get_node("/root/GameState").add_trust(int(payload))
		"add_influence":
			get_node("/root/GameState").add_influence(int(payload))
		"faction_delta":
			_apply_faction_delta(payload as Dictionary)
		"city_delta":
			_apply_city_delta(payload as Dictionary)
		"give_item":
			_apply_give_item(payload as Dictionary)
		"add_clue":
			get_node("/root/GameState").add_clue(String(payload))
		"add_debt":
			get_node("/root/GameState").add_debt(payload as Dictionary)
		"set_promise":
			get_node("/root/GameState").set_promise(payload as Dictionary)
		"trait_delta":
			_apply_trait_delta(payload as Dictionary)
		"add_memory":
			_apply_add_memory(payload as Dictionary)
		"start_quest":
			get_node("/root/QuestRunner").start_quest(String(payload))
		"set_quest_state":
			_apply_set_quest_state(payload as Dictionary)
		_:
			if STUBBED_KEYS.has(key):
				_stub(key, payload)
			else:
				push_warning("[EffectRunner] unknown effect key: %s" % key)

## `faction_delta`: {"id": ..., "amount": n} adds amount to that faction's standing.
func _apply_faction_delta(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	var id: String = String(payload.get("id", ""))
	var amount: int = int(payload.get("amount", 0))
	state.add_faction(id, amount)

## `city_delta`: {"var": ..., "amount": n} adds amount to that city variable.
func _apply_city_delta(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	var var_id: String = String(payload.get("var", ""))
	var amount: float = float(payload.get("amount", 0.0))
	state.set_city(var_id, state.get_city(var_id) + amount)

## `trait_delta`: {"npc": ..., "trait": ..., "amount": n} nudges that NPC's trait.
func _apply_trait_delta(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	state.add_trait(String(payload.get("npc", "")), String(payload.get("trait", "")), float(payload.get("amount", 0.0)))

## `add_memory`: {"npc": ..., "tag": ..., "weight": n, "public": bool} adds or
## refreshes a memory (section 18.4: npc/tag required; weight/public optional,
## default 1.0/false).
func _apply_add_memory(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	state.add_memory(
		String(payload.get("npc", "")),
		String(payload.get("tag", "")),
		float(payload.get("weight", 1.0)),
		bool(payload.get("public", false))
	)

## `set_quest_state`: {"id": ..., "state": ...} forces a quest/web's state
## (delegates to QuestRunner.force_state for the bookkeeping that state needs).
func _apply_set_quest_state(payload: Dictionary) -> void:
	get_node("/root/QuestRunner").force_state(String(payload.get("id", "")), String(payload.get("state", "")))

## `give_item`: {"id": ..., "qty": n} adds qty of the item to the inventory.
func _apply_give_item(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	state.add_item(String(payload.get("id", "")), int(payload.get("qty", 0)))

## Prints a placeholder for a not-yet-built effect and notifies EventBus; never errors.
func _stub(key: String, payload: Variant) -> void:
	print("[EffectRunner] STUB %s: %s (system not built yet)" % [key, payload])
	get_node("/root/EventBus").effect_stubbed.emit(key)
