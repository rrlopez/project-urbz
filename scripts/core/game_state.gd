class_name GameStateAutoload
extends Node
## Autoload. Holds and saves/loads the player's and world's runtime state:
## world flags, Community Trust/Influence, faction standings, city variables,
## inventory, clues, debts/promises/pinned connections (Kuwaderno, step 11),
## and the seeded RNG used for `chance` conditions and checks (D16.6:
## determinism — reload must not change outcomes). No clamping ranges are
## invented here for trust/influence/faction/city; see docs/wiki/open-questions.md.

## Fixed canon faction ids (reputation.md): Residents (Samahang Ilog), The
## Machine (Ang Pamilya), Business, Media, Church and Civil Society.
const FACTION_IDS: PackedStringArray = ["residents", "machine", "business", "media", "church_civil"]

## Named boolean world flags, e.g. {"met_kapitan_gar": true}.
var flags: Dictionary = {}
## Player Community Trust.
var trust: int = 0
## Player Influence.
var influence: int = 0
## Faction id -> standing value.
var factions: Dictionary = {}
## City variable id -> float value.
var city: Dictionary = {}
## Item id -> quantity held.
var inventory: Dictionary = {}
## Collected clue ids -> true.
var clues: Dictionary = {}
## Debts (data_templates.md section 8 save shape): Array of
## {id, direction, npc, size, note_key, created_day, due_day}.
var debts: Array = []
## Promises (data_templates.md section 8 save shape): Array of
## {id, npc, text_key, due_day, state}.
var promises: Array = []
## Clue-to-clue board connections: Array of {from, to} clue id pairs.
var pinned_connections: Array = []
## Seed for the deterministic RNG (next_roll); default until save-load exists.
var rng_seed: int = 1
## Number of rolls taken so far this session; advances the RNG seed input.
var roll_counter: int = 0
## Running counter for auto-generated debt ids ("d_%03d").
var _next_debt_number: int = 1
## NPC id -> {trait_id: float} (data_templates.md section 8 save shape
## npcs.<id>.traits); lazily seeded from data/npcs/<id>.json's `traits` on
## first read/write, so a save/load that overwrites this never gets re-seeded.
var npc_traits: Dictionary = {}
## NPC id -> Array of {tag, day, weight, public} (data_templates.md section 4/8
## npcs.<id>.memories).
var npc_memories: Dictionary = {}
## Quest/web id -> state ("locked"/"available"/"active"/"done"/"failed",
## data_templates.md section 15 `quests` save shape). Written only by
## QuestRunner (scripts/quests/quest_runner.gd).
var quest_states: Dictionary = {}
## Quest node id -> {"objective_index": int, "objective_started_day": int}
## (QuestRunner's own bookkeeping of in-progress objectives; not part of the
## section 15 save shape yet — see docs/wiki/open-questions.md).
var quest_progress: Dictionary = {}
## Array of {"quest_id", "timer_id", "start_day"} for every quest node timer
## currently running (data_templates.md section 5 `timers`).
var quest_timers: Array = []
## NPC id -> relationship value (int, no documented range yet; data_templates.md
## section 1 `npc_relationship` condition, section 2 `relationship_delta`
## effect). Default 0 for any NPC never nudged. Not yet part of the section 15
## save shape — see docs/wiki/open-questions.md.
var npc_relationships: Dictionary = {}
## NPC id -> Array[String] of that NPC's `schedule_overrides[].id`s force-
## activated by the `add_schedule_override` effect, regardless of their own
## `when` (data_templates.md section 2; Decision, docs/wiki/plans/step-14.md).
## Not yet part of the section 15 save shape — see docs/wiki/open-questions.md.
var active_schedule_overrides: Dictionary = {}
## Side-quest id -> Array[int] of `ripple[]` entry indices already fired
## (QuestRunner's own bookkeeping, data_templates.md section 6). Not yet part
## of the section 15 save shape — see docs/wiki/open-questions.md.
var side_quest_ripples_fired: Dictionary = {}
## NPC id -> {"state", "until_flag", "return_effects"} (data_templates.md
## section 3 `starting_state` / section 2 `set_npc_state`); lazily seeded from
## that NPC's `starting_state` (default "active") on first read, so a
## save/load that overwrites this never gets re-seeded. `npcs.<id>.state` is
## in the section 15 save shape, but this Dictionary's until_flag/return_effects
## bookkeeping is not yet — see docs/wiki/open-questions.md.
var npc_states: Dictionary = {}
## NPC id -> current location id override (data_templates.md section 2
## `move_npc_home`). Not yet part of the section 15 save shape (which only has
## `npcs.<id>.location`) — see docs/wiki/open-questions.md.
var npc_home_overrides: Dictionary = {}
## Ids of NPCs created at runtime via spawn_npc, not in the base roster
## (data_templates.md section 15 `spawned_npcs`).
var spawned_npcs: Array = []
## World rule id (data/rules/world_rules.json) -> day index it last fired
## (data_templates.md section 13 `cooldown_days`/`once`). Not yet part of the
## section 15 save shape — see docs/wiki/open-questions.md.
var world_rules_fired: Dictionary = {}
## "<npc_id>:<life_event_id>" -> true for every NPC `life_events[]` entry
## already fired (placeholder: once-only, docs/wiki/plans/step-15.md). Not yet
## part of the section 15 save shape — see docs/wiki/open-questions.md.
var life_events_fired: Dictionary = {}
## vacancy role id (data/rules/vacancies.json) -> consecutive days its holder
## has been non-active. Not yet part of the section 15 save shape — see
## docs/wiki/open-questions.md.
var vacancy_days: Dictionary = {}
## vacancy role id -> the npc id that filled it (data_templates.md section
## 13). Not yet part of the section 15 save shape — see docs/wiki/open-questions.md.
var filled_vacancies: Dictionary = {}
## Array of {"id", "reach", "believed", "corrected"} (data_templates.md
## section 15 `rumors`); written only by RumorSystem (scripts/rumors/rumor_system.gd).
var rumors: Array = []
## Ids of services unlocked via the `unlock_service` effect (data_templates.md
## section 3 `services`, e.g. "jeepney_fast_travel"). Not yet part of the
## section 15 save shape — see docs/wiki/open-questions.md.
var unlocked_services: Array = []
## Ids of scripted events (data/events/<id>.json, data_templates.md section
## 13) already played via `EventRunner.play_event`, so one can never fire
## twice. Not yet part of the section 15 save shape — see docs/wiki/open-questions.md.
var events_fired: Array[String] = []

## Autoload lifecycle: connects memory decay to EventBus.day_changed (daily,
## at decay_per_week/7, per docs/wiki/open-questions.md).
func _ready() -> void:
	seed_city_from_data()
	get_node("/root/EventBus").day_changed.connect(_on_day_changed)

## Applies one day of memory decay (data/rules/memory.json rates).
func _on_day_changed(_day_index: int) -> void:
	decay_memories(1)

## Sets flag_id to value (true by default) and emits EventBus.flag_set.
func set_flag(flag_id: String, value: bool = true) -> void:
	flags[flag_id] = value
	get_node("/root/EventBus").flag_set.emit(flag_id, value)

## Returns true if flag_id is set to true.
func has_flag(flag_id: String) -> bool:
	return bool(flags.get(flag_id, false))

## Adds qty of item_id to the inventory (qty may be negative; floors at 0).
func add_item(item_id: String, qty: int) -> void:
	var new_count: int = maxi(0, item_count(item_id) + qty)
	inventory[item_id] = new_count

## Returns how many of item_id the player holds (0 if none).
func item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

## Adds n to Community Trust and emits EventBus.trust_changed.
func add_trust(n: int) -> void:
	trust += n
	get_node("/root/EventBus").trust_changed.emit(trust)

## Adds n to Influence and emits EventBus.influence_changed.
func add_influence(n: int) -> void:
	influence += n
	get_node("/root/EventBus").influence_changed.emit(influence)

## Adds n to faction_id's standing and emits EventBus.faction_changed.
func add_faction(faction_id: String, n: int) -> void:
	factions[faction_id] = get_faction(faction_id) + n
	get_node("/root/EventBus").faction_changed.emit(faction_id, factions[faction_id])

## Returns the standing of faction_id, or 0 if unknown.
func get_faction(faction_id: String) -> int:
	return int(factions.get(faction_id, 0))

## Returns the value of city variable var_id, or 0.0 if unknown.
func get_city(var_id: String) -> float:
	return float(city.get(var_id, 0.0))

## Sets city variable var_id to value, clamped to 0-100, and emits
## EventBus.city_var_changed (skipped if the clamped value is unchanged).
func set_city(var_id: String, value: float) -> void:
	var clamped: float = clampf(value, 0.0, 100.0)
	if city.has(var_id) and float(city[var_id]) == clamped:
		return
	city[var_id] = clamped
	get_node("/root/EventBus").city_var_changed.emit(var_id, clamped)

## Seeds `city` from data/city_state/city_state.json's `vars` (data_templates.md
## section 12); pushes a warning and leaves `city` empty if that entry is
## missing. Does not emit city_var_changed (seeding is not a player-visible
## change). Called from `_ready` and `reset()`.
func seed_city_from_data() -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("city_state", "city_state")
	var vars_field: Variant = data.get("vars")
	if not (vars_field is Dictionary):
		push_warning("[GameState] seed_city_from_data: 'city_state' entry missing or has no 'vars'")
		city = {}
		return
	city = (vars_field as Dictionary).duplicate()

## Adds clue_id to the collected clues and emits EventBus.clue_added.
## Idempotent: adding the same clue id twice is a no-op the second time.
func add_clue(clue_id: String) -> void:
	clues[clue_id] = true
	get_node("/root/EventBus").clue_added.emit(clue_id)

## Adds a debt (data_templates.md section 8): payload needs direction/npc/size
## and may include note_key/due_day. Auto-assigns id "d_%03d" and created_day
## from GameClock's current day index, appends to `debts`, emits
## EventBus.debt_added, and returns the new debt's id.
func add_debt(payload: Dictionary) -> String:
	var id: String = "d_%03d" % _next_debt_number
	_next_debt_number += 1
	var debt: Dictionary = {
		"id": id,
		"direction": String(payload.get("direction", "")),
		"npc": String(payload.get("npc", "")),
		"size": String(payload.get("size", "")),
		"note_key": String(payload.get("note_key", "")),
		"created_day": get_node("/root/GameClock").get_day_index(),
		"due_day": payload.get("due_day", null),
	}
	debts.append(debt)
	get_node("/root/EventBus").debt_added.emit(debt)
	return id

## Returns the summed peso value (via debt_value) of every debt matching
## direction and npc.
func debt_total(direction: String, npc: String) -> int:
	var total: int = 0
	for debt_variant in debts:
		var debt: Dictionary = debt_variant
		if String(debt.get("direction", "")) == direction and String(debt.get("npc", "")) == npc:
			total += debt_value(String(debt.get("size", "")))
	return total

## Returns size's value from data/rules/debt_sizes.json (0 if size is unknown).
func debt_value(size: String) -> int:
	var sizes: Dictionary = get_node("/root/DataRegistry").get_entry("rules", "debt_sizes")
	return int(sizes.get(size, 0))

## Inserts a new promise or updates the existing one with a matching id
## (data_templates.md section 8: id, npc, text_key, due_day, state). Emits
## EventBus.promise_changed with the resulting promise Dictionary either way.
func set_promise(payload: Dictionary) -> void:
	var id: String = String(payload.get("id", ""))
	for i in range(promises.size()):
		var existing: Dictionary = promises[i]
		if String(existing.get("id", "")) == id:
			for key in payload.keys():
				existing[key] = payload[key]
			promises[i] = existing
			get_node("/root/EventBus").promise_changed.emit(existing)
			return
	var promise: Dictionary = {
		"id": id,
		"npc": String(payload.get("npc", "")),
		"text_key": String(payload.get("text_key", "")),
		"due_day": payload.get("due_day", null),
		"state": String(payload.get("state", "open")),
	}
	promises.append(promise)
	get_node("/root/EventBus").promise_changed.emit(promise)

## Lazily seeds npc_traits[npc_id] from data/npcs/<npc_id>.json's `traits`
## field (empty Dictionary if the NPC has none), unless already seeded.
func _ensure_traits_seeded(npc_id: String) -> void:
	if npc_traits.has(npc_id):
		return
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	var seeded: Dictionary = {}
	if npc_data.get("traits") is Dictionary:
		seeded = (npc_data["traits"] as Dictionary).duplicate(true)
	npc_traits[npc_id] = seeded

## Returns npc_id's current value for trait_id (0.0 if the NPC or trait is unknown).
func get_trait(npc_id: String, trait_id: String) -> float:
	_ensure_traits_seeded(npc_id)
	return float((npc_traits[npc_id] as Dictionary).get(trait_id, 0.0))

## Adds amount to npc_id's trait_id, clamped to that NPC's `trait_limits`
## (default min 0.0, max 1.0), and emits EventBus.npc_trait_changed.
func add_trait(npc_id: String, trait_id: String, amount: float) -> void:
	_ensure_traits_seeded(npc_id)
	var limits: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id).get("trait_limits", {})
	var min_value: float = float(limits.get("min", 0.0))
	var max_value: float = float(limits.get("max", 1.0))
	var current: float = float((npc_traits[npc_id] as Dictionary).get(trait_id, 0.0))
	var new_value: float = clampf(current + amount, min_value, max_value)
	(npc_traits[npc_id] as Dictionary)[trait_id] = new_value
	get_node("/root/EventBus").npc_trait_changed.emit(npc_id, trait_id, new_value)

## Returns the modifier ids active for npc_id's current traits (data/rules/traits.json).
func get_active_modifiers(npc_id: String) -> PackedStringArray:
	_ensure_traits_seeded(npc_id)
	var rules: Dictionary = get_node("/root/DataRegistry").get_entry("rules", "traits")
	return TraitRules.active_modifiers(npc_traits[npc_id] as Dictionary, rules)

## Adds a memory tag for npc_id (data_templates.md section 4: tag/day/weight/
## public), or refreshes it (resets day and weight) if that tag already
## exists for this NPC. Emits EventBus.npc_memory_added either way.
func add_memory(npc_id: String, tag: String, weight: float = 1.0, public: bool = false) -> void:
	if not npc_memories.has(npc_id):
		npc_memories[npc_id] = []
	var memories: Array = npc_memories[npc_id]
	var day: int = get_node("/root/GameClock").get_day_index()
	for i in range(memories.size()):
		var memory: Dictionary = memories[i]
		if String(memory.get("tag", "")) == tag:
			memory["day"] = day
			memory["weight"] = weight
			memory["public"] = public
			memories[i] = memory
			get_node("/root/EventBus").npc_memory_added.emit(npc_id, tag)
			return
	memories.append({"tag": tag, "day": day, "weight": weight, "public": public})
	get_node("/root/EventBus").npc_memory_added.emit(npc_id, tag)

## Returns true if npc_id has a memory with this tag.
func has_memory(npc_id: String, tag: String) -> bool:
	for memory_variant in (npc_memories.get(npc_id, []) as Array):
		var memory: Dictionary = memory_variant
		if String(memory.get("tag", "")) == tag:
			return true
	return false

## Returns npc_id's memories Array ({tag, day, weight, public}), empty if none.
func get_memories(npc_id: String) -> Array:
	return npc_memories.get(npc_id, [])

## Applies days worth of memory decay (data/rules/memory.json rates) to every
## NPC's memories, removing any that drop to or below min_weight.
func decay_memories(days: int) -> void:
	var memory_rules: Dictionary = get_node("/root/DataRegistry").get_entry("rules", "memory")
	for npc_id in npc_memories.keys():
		npc_memories[npc_id] = TraitRules.decay_memories(npc_memories[npc_id], days, memory_rules)

## Returns id's current quest/web state (data_templates.md section 1 `quest`
## condition states), defaulting to "locked" for anything not yet recorded.
func get_quest_state(id: String) -> String:
	return String(quest_states.get(id, "locked"))

## Sets id's quest/web state and emits EventBus.quest_state_changed.
func set_quest_state(id: String, state: String) -> void:
	quest_states[id] = state
	get_node("/root/EventBus").quest_state_changed.emit(id, state)

## Returns npc_id's current relationship value (0 if never nudged).
func get_relationship(npc_id: String) -> int:
	return int(npc_relationships.get(npc_id, 0))

## Adds amount to npc_id's relationship value (no clamp; open-questions.md)
## and emits EventBus.relationship_changed.
func add_relationship(npc_id: String, amount: int) -> void:
	var new_value: int = get_relationship(npc_id) + amount
	npc_relationships[npc_id] = new_value
	get_node("/root/EventBus").relationship_changed.emit(npc_id, new_value)

## Force-activates override_id on npc_id's schedule regardless of its own
## `when` (idempotent: adding the same id twice is a no-op the second time),
## and emits EventBus.schedule_overrides_changed so NpcDirector re-resolves it.
func add_schedule_override(npc_id: String, override_id: String) -> void:
	var ids: Array = active_schedule_overrides.get(npc_id, [])
	if not ids.has(override_id):
		ids.append(override_id)
	active_schedule_overrides[npc_id] = ids
	get_node("/root/EventBus").schedule_overrides_changed.emit(npc_id)

## Lazily seeds npc_states[npc_id] from that NPC's data `starting_state`
## (default "active"), unless already seeded.
func _ensure_npc_state_seeded(npc_id: String) -> void:
	if npc_states.has(npc_id):
		return
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	npc_states[npc_id] = {
		"state": String(npc_data.get("starting_state", "active")),
		"until_flag": "",
		"return_effects": [],
	}

## Returns npc_id's current lifecycle state ("active"/"hidden"/"relocated"/
## "gone", data_templates.md section 1 `npc_state` condition), seeded from
## `starting_state` on first read.
func get_npc_state(npc_id: String) -> String:
	_ensure_npc_state_seeded(npc_id)
	return String((npc_states[npc_id] as Dictionary).get("state", "active"))

## Returns npc_id's full state entry ({"state","until_flag","return_effects"}),
## seeded on first read. Callers that mutate it (e.g. NpcLifecycle attaching
## return_effects) must write the modified Dictionary back to npc_states[npc_id].
func get_npc_state_entry(npc_id: String) -> Dictionary:
	_ensure_npc_state_seeded(npc_id)
	return npc_states[npc_id]

## `set_npc_state` effect (data_templates.md section 2): sets npc_id's
## lifecycle state; until_flag/return_effects (optional) are remembered so
## NpcLifecycle can return the NPC to "active" and run return_effects exactly
## once that flag is set. Emits EventBus.npc_state_changed.
func set_npc_state(npc_id: String, state: String, until_flag: String = "", return_effects: Array = []) -> void:
	npc_states[npc_id] = {"state": state, "until_flag": until_flag, "return_effects": return_effects}
	get_node("/root/EventBus").npc_state_changed.emit(npc_id, state)

## `move_npc_home` effect (data_templates.md section 2): overrides npc_id's
## current location without changing its lifecycle state. Emits
## EventBus.npc_home_changed.
func set_npc_home(npc_id: String, location_id: String) -> void:
	npc_home_overrides[npc_id] = location_id
	get_node("/root/EventBus").npc_home_changed.emit(npc_id, location_id)

## Returns npc_id's home-location override, or "" if none set.
func get_npc_home(npc_id: String) -> String:
	return String(npc_home_overrides.get(npc_id, ""))

## `spawn_npc` effect (data_templates.md section 2): adds npc_id to
## spawned_npcs and sets its state to "active" (data_templates.md section 15
## `spawned_npcs`; the spec card's required test: spawning "becomes
## visible/schedulable"), emitting EventBus.npc_spawned (and, via
## set_npc_state, npc_state_changed). Spawning the same id twice is a no-op
## that warns (never errors) — docs/wiki/open-questions.md.
func spawn_npc(npc_id: String) -> void:
	if is_spawned(npc_id):
		push_warning("[GameState] spawn_npc: '%s' already spawned" % npc_id)
		return
	spawned_npcs.append(npc_id)
	set_npc_state(npc_id, "active")
	get_node("/root/EventBus").npc_spawned.emit(npc_id)

## Returns whether npc_id was added to spawned_npcs at runtime.
func is_spawned(npc_id: String) -> bool:
	return spawned_npcs.has(npc_id)

## Returns rumor_id's current entry ({"id","reach","believed","corrected"}),
## or {} if it has never been started.
func get_rumor_entry(rumor_id: String) -> Dictionary:
	for entry_variant in rumors:
		var entry: Dictionary = entry_variant
		if String(entry.get("id", "")) == rumor_id:
			return entry
	return {}

## `start_rumor` effect (data_templates.md section 2/14): adds rumor_id with
## reach 0.0, not yet believed/corrected. No-op (idempotent) if already
## started. Emits EventBus.rumor_started.
func start_rumor(rumor_id: String) -> void:
	if not get_rumor_entry(rumor_id).is_empty():
		return
	rumors.append({"id": rumor_id, "reach": 0.0, "believed": false, "corrected": false})
	get_node("/root/EventBus").rumor_started.emit(rumor_id)

## Sets rumor_id's reach (RumorSystem's hourly spread tick) and emits
## EventBus.rumor_spread. No-op if rumor_id was never started.
func set_rumor_reach(rumor_id: String, reach: float) -> void:
	for i in range(rumors.size()):
		var entry: Dictionary = rumors[i]
		if String(entry.get("id", "")) == rumor_id:
			entry["reach"] = reach
			rumors[i] = entry
			get_node("/root/EventBus").rumor_spread.emit(rumor_id, reach)
			return

## Marks rumor_id believed (RumorSystem has already run its
## effects_when_believed) and emits EventBus.rumor_believed. No-op if never
## started, already believed, or already corrected.
func believe_rumor(rumor_id: String) -> void:
	for i in range(rumors.size()):
		var entry: Dictionary = rumors[i]
		if String(entry.get("id", "")) != rumor_id:
			continue
		if bool(entry.get("believed", false)) or bool(entry.get("corrected", false)):
			return
		entry["believed"] = true
		rumors[i] = entry
		get_node("/root/EventBus").rumor_believed.emit(rumor_id)
		return

## Marks rumor_id corrected (stopping further spread/belief) and emits
## EventBus.rumor_corrected. No-op if never started or already corrected.
func correct_rumor(rumor_id: String, correction_id: String) -> void:
	for i in range(rumors.size()):
		var entry: Dictionary = rumors[i]
		if String(entry.get("id", "")) != rumor_id:
			continue
		if bool(entry.get("corrected", false)):
			return
		entry["corrected"] = true
		rumors[i] = entry
		get_node("/root/EventBus").rumor_corrected.emit(rumor_id, correction_id)
		return

## `unlock_service` effect (data_templates.md section 2/3): adds service_id to
## unlocked_services (idempotent) and emits EventBus.service_unlocked.
func unlock_service(service_id: String) -> void:
	if unlocked_services.has(service_id):
		return
	unlocked_services.append(service_id)
	get_node("/root/EventBus").service_unlocked.emit(service_id)

## Returns whether service_id has been unlocked via unlock_service.
func is_service_unlocked(service_id: String) -> bool:
	return unlocked_services.has(service_id)

## Returns a deterministic, reproducible float in [0,1): seeds a fresh
## RandomNumberGenerator from hash([rng_seed, roll_counter]), then advances
## roll_counter so the next call yields a different value with the same seed.
func next_roll() -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, roll_counter])
	roll_counter += 1
	return rng.randf()

## Resets all runtime state to defaults (used by tests and new-game start).
func reset() -> void:
	flags = {}
	trust = 0
	influence = 0
	factions = {}
	city = {}
	seed_city_from_data()
	inventory = {}
	clues = {}
	debts = []
	promises = []
	pinned_connections = []
	npc_traits = {}
	npc_memories = {}
	quest_states = {}
	quest_progress = {}
	quest_timers = []
	npc_relationships = {}
	active_schedule_overrides = {}
	side_quest_ripples_fired = {}
	npc_states = {}
	npc_home_overrides = {}
	spawned_npcs = []
	world_rules_fired = {}
	life_events_fired = {}
	vacancy_days = {}
	filled_vacancies = {}
	rumors = []
	unlocked_services = []
	events_fired = []
	rng_seed = 1
	roll_counter = 0
	_next_debt_number = 1
