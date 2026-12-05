class_name EffectRunnerAutoload
extends Node
## Autoload. Runs the shared effect language (data templates section 2,
## extended by 18.4): an ordered Array of single-key effect Dictionaries.
## Effects for systems not built yet are stubbed (printed + EventBus.effect_stubbed)
## instead of erroring, so content can reference them before the system exists.

## Effect keys from sections 2/18.4 with no backing system yet; stubbed, never error.
## Jobs (start_job/promote_job/quit_job/fire_from_job/add_job_performance/add_pesos)
## remain stubbed until Step 24.
const STUBBED_KEYS: PackedStringArray = [
	"unlock_district", "set_skill_level",
	"start_job", "promote_job", "quit_job", "fire_from_job",
	"add_job_performance", "add_pesos",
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
		"relationship_delta":
			_apply_relationship_delta(payload as Dictionary)
		"add_schedule_override":
			_apply_add_schedule_override(payload as Dictionary)
		"add_memory":
			_apply_add_memory(payload as Dictionary)
		"start_quest":
			get_node("/root/QuestRunner").start_quest(String(payload))
		"set_quest_state":
			_apply_set_quest_state(payload as Dictionary)
		"set_npc_state":
			_apply_set_npc_state(payload as Dictionary)
		"move_npc_home":
			_apply_move_npc_home(payload as Dictionary)
		"spawn_npc":
			get_node("/root/GameState").spawn_npc(String(payload))
		"start_rumor":
			get_node("/root/RumorSystem").start_rumor(String(payload))
		"unlock_service":
			get_node("/root/GameState").unlock_service(String(payload))
		"play_event":
			get_node("/root/EventBus").play_event_requested.emit(String(payload))
		"add_skill_xp":
			_apply_add_skill_xp(payload as Dictionary)
		"add_stat":
			_apply_add_stat(payload as Dictionary)
		"add_growth_points":
			_apply_add_growth_points(int(payload))
		"add_perk":
			_apply_add_perk(String(payload))
		"add_title":
			_apply_add_title(String(payload))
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

## `relationship_delta`: {"npc": ..., "amount": n} nudges that NPC's
## relationship value (no clamp; docs/wiki/open-questions.md).
func _apply_relationship_delta(payload: Dictionary) -> void:
	get_node("/root/GameState").add_relationship(String(payload.get("npc", "")), int(payload.get("amount", 0)))

## `add_schedule_override`: {"npc": ..., "override_id": ...} force-activates
## that NPC's named `schedule_overrides[]` entry (idempotent) regardless of its
## own `when`. Warns (never errors) if the NPC or override id isn't found in data.
func _apply_add_schedule_override(payload: Dictionary) -> void:
	var npc_id: String = String(payload.get("npc", ""))
	var override_id: String = String(payload.get("override_id", ""))
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	if npc_data.is_empty():
		push_warning("[EffectRunner] add_schedule_override: npc '%s' not found" % npc_id)
		return
	var found: bool = false
	for override_variant in npc_data.get("schedule_overrides", []):
		if String((override_variant as Dictionary).get("id", "")) == override_id:
			found = true
			break
	if not found:
		push_warning("[EffectRunner] add_schedule_override: override '%s' not found on npc '%s'" % [override_id, npc_id])
		return
	get_node("/root/GameState").add_schedule_override(npc_id, override_id)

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

## `set_npc_state`: {"npc": ..., "state": ..., "until_flag"?: ...} sets that
## NPC's lifecycle state. A bare effect-language call has no `return_effects`
## of its own; NpcLifecycle (scripts/npc/npc_lifecycle.gd) attaches a life
## event's `return_effects` directly via GameState after running its effects.
func _apply_set_npc_state(payload: Dictionary) -> void:
	get_node("/root/GameState").set_npc_state(
		String(payload.get("npc", "")),
		String(payload.get("state", "")),
		String(payload.get("until_flag", ""))
	)

## `move_npc_home`: {"npc": ..., "location": ...} overrides that NPC's current
## location without changing its lifecycle state.
func _apply_move_npc_home(payload: Dictionary) -> void:
	get_node("/root/GameState").set_npc_home(String(payload.get("npc", "")), String(payload.get("location", "")))

## `give_item`: {"id": ..., "qty": n} adds qty of the item to the inventory.
func _apply_give_item(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	state.add_item(String(payload.get("id", "")), int(payload.get("qty", 0)))

## `add_skill_xp`: {"skill": id, "amount": n} grants base XP to a skill.
func _apply_add_skill_xp(payload: Dictionary) -> void:
	get_node("/root/GameState").add_skill_xp(
		String(payload.get("skill", "")), float(payload.get("amount", 0.0))
	)

## `add_stat`: {"stat": id, "amount": n} raises/lowers a stat by n, clamped.
func _apply_add_stat(payload: Dictionary) -> void:
	var state: Node = get_node("/root/GameState")
	var stat_id: String = String(payload.get("stat", ""))
	var amount: int = int(payload.get("amount", 0))
	state.set_stat(stat_id, state.get_stat(stat_id) + amount)

## `add_growth_points`: int n adds n Growth Points to GameState.
func _apply_add_growth_points(n: int) -> void:
	var state: Node = get_node("/root/GameState")
	state.growth_points += n
	get_node("/root/EventBus").growth_points_changed.emit(state.growth_points)

## `add_perk`: perk_id string — delegates to GameState.add_perk.
func _apply_add_perk(perk_id: String) -> void:
	get_node("/root/GameState").add_perk(perk_id)

## `add_title`: title_id string — delegates to GameState.add_title.
func _apply_add_title(title_id: String) -> void:
	get_node("/root/GameState").add_title(title_id)

## Prints a placeholder for a not-yet-built effect and notifies EventBus; never errors.
func _stub(key: String, payload: Variant) -> void:
	print("[EffectRunner] STUB %s: %s (system not built yet)" % [key, payload])
	get_node("/root/EventBus").effect_stubbed.emit(key)
