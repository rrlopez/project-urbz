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
## Ids of tutorial steps (data/tutorial/tutorial_steps.json) already completed
## (data_templates.md section 19/15 `tutorial.completed_steps`, added Step
## 20), so a reload/Continue never re-shows a finished prompt.
var completed_tutorial_steps: Array[String] = []
## Transient (not part of to_save/from_save): set by MainMenu's New Game
## button right before change_scene_to_file, consumed by the gameplay scene's
## own _ready() to fire EventBus.game_started_new once it's actually loaded
## (Step 20; see godot-api-notes.md 2026-12-04 for why this isn't just an
## `await` after the scene change).
var is_new_game: bool = false

## Player stat id -> int value (1–10). Six stats: sipag/diskarte/pakikisama/
## talino/tapang/tibay (data_templates.md section 18.1).
var stats: Dictionary = {}
## Unspent Growth Points (data_templates.md section 18.1).
var growth_points: int = 0
## Skill id -> {level: int, xp: float} (data_templates.md section 18.2).
var skills: Dictionary = {}
## Owned perk ids (data_templates.md section 18.3).
var perks: Array[String] = []
## Earned title ids (data_templates.md section 18.8).
var titles: Array[String] = []
## Log of past checks: Array of {id, day, result} (data_templates.md section 18.9).
var check_log: Array = []
## skill_id -> Array[int] of GP milestone levels already claimed (3/6/9).
var claimed_gp_milestones: Dictionary = {}
## skill_id -> int count of times that skill was used today (diminishing returns).
var daily_action_counters: Dictionary = {}
## skill_id -> bool: true when the level 6 mentor cap is lifted for that skill.
var mentor_unlocked: Dictionary = {}

## Autoload lifecycle: connects memory decay to EventBus.day_changed (daily,
## at decay_per_week/7, per docs/wiki/open-questions.md).
func _ready() -> void:
	seed_city_from_data()
	get_node("/root/EventBus").day_changed.connect(_on_day_changed)

## Applies one day of memory decay and resets daily skill action counters.
func _on_day_changed(_day_index: int) -> void:
	decay_memories(1)
	daily_action_counters = {}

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

## Marks tutorial step_id completed (idempotent); TutorialDirector calls this
## when a step's `complete_on` condition fires.
func complete_tutorial_step(step_id: String) -> void:
	if not completed_tutorial_steps.has(step_id):
		completed_tutorial_steps.append(step_id)

## Returns whether tutorial step_id has already been completed.
func is_tutorial_step_completed(step_id: String) -> bool:
	return completed_tutorial_steps.has(step_id)

## Returns a deterministic, reproducible float in [0,1): seeds a fresh
## RandomNumberGenerator from hash([rng_seed, roll_counter]), then advances
## roll_counter so the next call yields a different value with the same seed.
func next_roll() -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, roll_counter])
	roll_counter += 1
	return rng.randf()

## Returns the next auto-generated debt id's running counter (SaveManager
## round-trips this via to_save/from_save so a loaded game's new debts don't
## collide with/reuse pre-save ids).
func get_next_debt_number() -> int:
	return _next_debt_number

## Returns a deep copy of the skills Dictionary with int/float casts preserved.
func _duplicate_skills() -> Dictionary:
	var result: Dictionary = {}
	for skill_id_variant in skills.keys():
		var skill_id: String = String(skill_id_variant)
		var entry: Dictionary = skills[skill_id]
		result[skill_id] = {"level": int(entry.get("level", 0)), "xp": float(entry.get("xp", 0.0))}
	return result

## Returns a deep copy of claimed_gp_milestones with int Array elements.
func _duplicate_claimed_milestones() -> Dictionary:
	var result: Dictionary = {}
	for skill_id_variant in claimed_gp_milestones.keys():
		var skill_id: String = String(skill_id_variant)
		var levels: Array = []
		for level_variant in (claimed_gp_milestones[skill_id] as Array):
			levels.append(int(level_variant))
		result[skill_id] = levels
	return result

## Returns this autoload's full contribution to the section 15 save shape
## (data_templates.md section 15, plus the extra bookkeeping keys agreed for
## Step 19: `rng`, `unlocked_services`, `events_fired`, `quest_progress`,
## `side_quest_ripples_fired`, `npc_extra`, `world_rules_fired`,
## `life_events_fired`, `vacancy_days`, `filled_vacancies`). NPC ids included
## are the union of every GameState dict ever keyed by that NPC (anything
## never touched is left to NpcDirector's own lazy re-seeding from data on
## load). `npcs.<id>.location` is always written "" here: it is write-only
## from NpcDirector's live block (SaveManager fills it in), never restored.
## SaveManager merges this under a shared save Dictionary alongside
## clock/player.needs/player.position, which live in other autoloads.
func to_save() -> Dictionary:
	var npc_ids: Dictionary = {}
	for npc_id in npc_traits.keys():
		npc_ids[npc_id] = true
	for npc_id in npc_memories.keys():
		npc_ids[npc_id] = true
	for npc_id in npc_relationships.keys():
		npc_ids[npc_id] = true
	for npc_id in npc_states.keys():
		npc_ids[npc_id] = true
	for npc_id in active_schedule_overrides.keys():
		npc_ids[npc_id] = true
	for npc_id in npc_home_overrides.keys():
		npc_ids[npc_id] = true
	var npcs: Dictionary = {}
	var npc_extra: Dictionary = {}
	for npc_id_variant in npc_ids.keys():
		var npc_id: String = String(npc_id_variant)
		var state_entry: Dictionary = get_npc_state_entry(npc_id)
		npcs[npc_id] = {
			"state": String(state_entry.get("state", "active")),
			"location": "",
			"traits": (npc_traits.get(npc_id, {}) as Dictionary).duplicate(true),
			"relationship": get_relationship(npc_id),
			"memories": (npc_memories.get(npc_id, []) as Array).duplicate(true),
			"active_overrides": (active_schedule_overrides.get(npc_id, []) as Array).duplicate(true),
		}
		npc_extra[npc_id] = {
			"until_flag": String(state_entry.get("until_flag", "")),
			"return_effects": (state_entry.get("return_effects", []) as Array).duplicate(true),
			"home_override": get_npc_home(npc_id),
		}
	var flags_array: Array = []
	for flag_id in flags.keys():
		if bool(flags[flag_id]):
			flags_array.append(String(flag_id))
	return {
		"player": {
			"trust": trust, "influence": influence, "inventory": inventory.duplicate(true),
			"stats": stats.duplicate(true),
			"growth_points": growth_points,
			"skills": _duplicate_skills(),
			"perks": perks.duplicate(),
			"titles": titles.duplicate(),
			"check_log": check_log.duplicate(true),
			"claimed_gp_milestones": _duplicate_claimed_milestones(),
			"daily_action_counters": daily_action_counters.duplicate(true),
			"mentor_unlocked": mentor_unlocked.duplicate(true),
		},
		"factions": factions.duplicate(true),
		"city": city.duplicate(true),
		"flags": flags_array,
		"quests": quest_states.duplicate(true),
		"npcs": npcs,
		"spawned_npcs": spawned_npcs.duplicate(true),
		"kuwaderno": {
			"debts": debts.duplicate(true),
			"promises": promises.duplicate(true),
			"collected_clues": clues.keys(),
			"pinned_connections": pinned_connections.duplicate(true),
			"next_debt_number": _next_debt_number,
		},
		"timers": quest_timers.duplicate(true),
		"rumors": rumors.duplicate(true),
		"rng": {"seed": rng_seed, "roll_counter": roll_counter},
		"unlocked_services": unlocked_services.duplicate(true),
		"events_fired": events_fired.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"side_quest_ripples_fired": side_quest_ripples_fired.duplicate(true),
		"npc_extra": npc_extra,
		"world_rules_fired": world_rules_fired.duplicate(true),
		"life_events_fired": life_events_fired.duplicate(true),
		"vacancy_days": vacancy_days.duplicate(true),
		"filled_vacancies": filled_vacancies.duplicate(true),
		"tutorial": {"completed_steps": completed_tutorial_steps.duplicate()},
	}

## Restores this autoload's fields from a save Dictionary built by to_save
## (after SaveLogic.migrate), re-casting every JSON-float-turned-int field
## with int() (data_templates.md section 16 risk: JSON parsing turns ints
## into floats). Does not touch clock/needs/player position (SaveManager
## handles those, which live in other autoloads) and does not restore
## npcs.<id>.location (write-only; NpcDirector recomputes it on game_loaded).
## Callers should call reset() first so any field with no save entry starts
## from a clean default rather than a stale pre-load value.
func from_save(d: Dictionary) -> void:
	var player: Dictionary = d.get("player", {})
	trust = int(player.get("trust", 0))
	influence = int(player.get("influence", 0))
	inventory = _int_dict(player.get("inventory", {}))
	stats = _int_dict(player.get("stats", {}))
	growth_points = int(player.get("growth_points", 0))
	skills = _cast_skills(player.get("skills", {}))
	perks = []
	for perk_id_variant in (player.get("perks", []) as Array):
		perks.append(String(perk_id_variant))
	titles = []
	for title_id_variant in (player.get("titles", []) as Array):
		titles.append(String(title_id_variant))
	check_log = (player.get("check_log", []) as Array).duplicate(true)
	claimed_gp_milestones = _cast_claimed_milestones(player.get("claimed_gp_milestones", {}))
	daily_action_counters = _int_dict(player.get("daily_action_counters", {}))
	mentor_unlocked = {}
	for skill_id_variant in (player.get("mentor_unlocked", {}) as Dictionary).keys():
		mentor_unlocked[String(skill_id_variant)] = bool(player["mentor_unlocked"][skill_id_variant])
	factions = _int_dict(d.get("factions", {}))
	city = _float_dict(d.get("city", {}))
	flags = {}
	for flag_id_variant in (d.get("flags", []) as Array):
		flags[String(flag_id_variant)] = true
	quest_states = (d.get("quests", {}) as Dictionary).duplicate(true)
	var npcs: Dictionary = d.get("npcs", {})
	var npc_extra: Dictionary = d.get("npc_extra", {})
	npc_traits = {}
	npc_memories = {}
	npc_relationships = {}
	npc_states = {}
	active_schedule_overrides = {}
	npc_home_overrides = {}
	for npc_id_variant in npcs.keys():
		var npc_id: String = String(npc_id_variant)
		var entry: Dictionary = npcs[npc_id]
		npc_traits[npc_id] = _float_dict(entry.get("traits", {}))
		npc_relationships[npc_id] = int(entry.get("relationship", 0))
		npc_memories[npc_id] = _cast_memories(entry.get("memories", []))
		active_schedule_overrides[npc_id] = (entry.get("active_overrides", []) as Array).duplicate(true)
		var extra: Dictionary = npc_extra.get(npc_id, {})
		npc_states[npc_id] = {
			"state": String(entry.get("state", "active")),
			"until_flag": String(extra.get("until_flag", "")),
			"return_effects": (extra.get("return_effects", []) as Array).duplicate(true),
		}
		var home_override: String = String(extra.get("home_override", ""))
		if not home_override.is_empty():
			npc_home_overrides[npc_id] = home_override
	spawned_npcs = (d.get("spawned_npcs", []) as Array).duplicate(true)
	var kuwaderno: Dictionary = d.get("kuwaderno", {})
	debts = _cast_debts(kuwaderno.get("debts", []))
	promises = _cast_promises(kuwaderno.get("promises", []))
	clues = {}
	for clue_id_variant in (kuwaderno.get("collected_clues", []) as Array):
		clues[String(clue_id_variant)] = true
	pinned_connections = (kuwaderno.get("pinned_connections", []) as Array).duplicate(true)
	_next_debt_number = int(kuwaderno.get("next_debt_number", 1))
	quest_timers = _cast_timers(d.get("timers", []))
	rumors = _cast_rumors(d.get("rumors", []))
	var rng: Dictionary = d.get("rng", {})
	rng_seed = int(rng.get("seed", 1))
	roll_counter = int(rng.get("roll_counter", 0))
	unlocked_services = (d.get("unlocked_services", []) as Array).duplicate(true)
	events_fired = []
	for event_id_variant in (d.get("events_fired", []) as Array):
		events_fired.append(String(event_id_variant))
	quest_progress = _cast_quest_progress(d.get("quest_progress", {}))
	side_quest_ripples_fired = _cast_ripples_fired(d.get("side_quest_ripples_fired", {}))
	world_rules_fired = _int_dict(d.get("world_rules_fired", {}))
	life_events_fired = (d.get("life_events_fired", {}) as Dictionary).duplicate(true)
	vacancy_days = _int_dict(d.get("vacancy_days", {}))
	filled_vacancies = (d.get("filled_vacancies", {}) as Dictionary).duplicate(true)
	completed_tutorial_steps = []
	for step_id_variant in (d.get("tutorial", {}) as Dictionary).get("completed_steps", []):
		completed_tutorial_steps.append(String(step_id_variant))

## Returns a copy of d with every value cast to int (JSON round-trip helper).
func _int_dict(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key_variant in d.keys():
		result[String(key_variant)] = int(d[key_variant])
	return result

## Returns a copy of d with every value cast to float (JSON round-trip helper).
func _float_dict(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key_variant in d.keys():
		result[String(key_variant)] = float(d[key_variant])
	return result

## Casts a saved memories Array's day/weight/public/tag fields back to their
## real types (data_templates.md section 4 memory shape).
func _cast_memories(arr: Array) -> Array:
	var result: Array = []
	for entry_variant in arr:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate(true)
		entry["day"] = int(entry.get("day", 0))
		entry["weight"] = float(entry.get("weight", 0.0))
		entry["public"] = bool(entry.get("public", false))
		entry["tag"] = String(entry.get("tag", ""))
		result.append(entry)
	return result

## Casts a saved rumors Array's reach/believed/corrected/id fields back to
## their real types (data_templates.md section 15 `rumors` shape).
func _cast_rumors(arr: Array) -> Array:
	var result: Array = []
	for entry_variant in arr:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate(true)
		entry["id"] = String(entry.get("id", ""))
		entry["reach"] = float(entry.get("reach", 0.0))
		entry["believed"] = bool(entry.get("believed", false))
		entry["corrected"] = bool(entry.get("corrected", false))
		result.append(entry)
	return result

## Casts a saved debts Array's created_day/due_day fields back to int
## (due_day may legitimately be null, data_templates.md section 8).
func _cast_debts(arr: Array) -> Array:
	var result: Array = []
	for entry_variant in arr:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate(true)
		if entry.has("created_day"):
			entry["created_day"] = int(entry["created_day"])
		if entry.get("due_day") != null:
			entry["due_day"] = int(entry["due_day"])
		result.append(entry)
	return result

## Casts a saved promises Array's due_day field back to int (may be null).
func _cast_promises(arr: Array) -> Array:
	var result: Array = []
	for entry_variant in arr:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate(true)
		if entry.get("due_day") != null:
			entry["due_day"] = int(entry["due_day"])
		result.append(entry)
	return result

## Casts a saved quest_timers Array's start_day field back to int.
func _cast_timers(arr: Array) -> Array:
	var result: Array = []
	for entry_variant in arr:
		var entry: Dictionary = (entry_variant as Dictionary).duplicate(true)
		entry["start_day"] = int(entry.get("start_day", 0))
		result.append(entry)
	return result

## Casts a saved quest_progress Dictionary's objective_index/
## objective_started_day fields back to int.
func _cast_quest_progress(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key_variant in d.keys():
		var entry: Dictionary = (d[key_variant] as Dictionary).duplicate(true)
		if entry.has("objective_index"):
			entry["objective_index"] = int(entry["objective_index"])
		if entry.has("objective_started_day"):
			entry["objective_started_day"] = int(entry["objective_started_day"])
		result[String(key_variant)] = entry
	return result

## Casts a saved skills Dictionary ({id: {level, xp}}) back to typed values.
func _cast_skills(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for skill_id_variant in d.keys():
		var skill_id: String = String(skill_id_variant)
		var entry: Dictionary = (d[skill_id_variant] as Dictionary).duplicate(true)
		entry["level"] = int(entry.get("level", 0))
		entry["xp"] = float(entry.get("xp", 0.0))
		result[skill_id] = entry
	return result

## Casts a saved claimed_gp_milestones Dictionary's Array[int] values.
func _cast_claimed_milestones(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for skill_id_variant in d.keys():
		var skill_id: String = String(skill_id_variant)
		var levels: Array = []
		for level_variant in (d[skill_id_variant] as Array):
			levels.append(int(level_variant))
		result[skill_id] = levels
	return result

## Casts a saved side_quest_ripples_fired Dictionary's Array[int] values back
## from Array[float] (JSON round-trip helper).
func _cast_ripples_fired(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key_variant in d.keys():
		var ints: Array = []
		for n_variant in (d[key_variant] as Array):
			ints.append(int(n_variant))
		result[String(key_variant)] = ints
	return result

## Returns the current value of stat_id, or 0 if not yet set.
## (Baseline 2 is applied during character creation via StatMath.apply_creation.)
func get_stat(stat_id: String) -> int:
	return int(stats.get(stat_id, 0))

## Sets stat_id to v, clamped to 1–10, and emits EventBus.stat_changed.
func set_stat(stat_id: String, v: int) -> void:
	stats[stat_id] = clampi(v, 1, 10)
	get_node("/root/EventBus").stat_changed.emit(stat_id, stats[stat_id])

## Grants base_xp of skill_id, applying the XP formula (linked stat, Talino
## bonus, diminishing returns), levels up if threshold crossed, awards GP
## milestones, and emits EventBus.skill_xp_gained / skill_level_up /
## perk_choice_available / growth_points_changed as appropriate.
func add_skill_xp(skill_id: String, base_xp: float) -> void:
	if not skills.has(skill_id):
		skills[skill_id] = {"level": 0, "xp": 0.0}
	var entry: Dictionary = skills[skill_id]
	var current_level: int = int(entry.get("level", 0))
	# Mentor gate: cannot gain XP above level 6 without unlock.
	if SkillMath.mentor_required(current_level, bool(mentor_unlocked.get(skill_id, false))):
		push_warning("[GameState] add_skill_xp: mentor required for '%s' at level %d" % [skill_id, current_level])
		return
	# Look up linked stat.
	var registry: Node = get_node("/root/DataRegistry")
	var skills_data: Dictionary = registry.get_entry("skills", "skills")
	var linked_stat: String = ""
	for skill_def_variant in (skills_data.get("skills", []) as Array):
		var skill_def: Dictionary = skill_def_variant
		if String(skill_def.get("id", "")) == skill_id:
			linked_stat = String(skill_def.get("linked_stat", ""))
	var linked_stat_val: int = get_stat(linked_stat) if not linked_stat.is_empty() else 2
	var talino_val: int = get_stat("talino")
	var day_count: int = int(daily_action_counters.get(skill_id, 0))
	var xp_earned: float = SkillMath.xp_gain(base_xp, linked_stat_val, talino_val, day_count)
	daily_action_counters[skill_id] = day_count + 1
	var breakdown: Dictionary = {
		"base": base_xp, "linked_stat": linked_stat_val, "talino": talino_val,
		"day_actions": day_count, "final": xp_earned
	}
	get_node("/root/EventBus").skill_xp_gained.emit(skill_id, xp_earned, breakdown)
	var new_xp: float = float(entry.get("xp", 0.0)) + xp_earned
	# Level up loop.
	var max_level: int = int(skills_data.get("levels", {}).get("max", 10))
	while current_level < max_level:
		var xp_needed: int = SkillMath.xp_to_level_up(current_level)
		if new_xp < float(xp_needed):
			break
		new_xp -= float(xp_needed)
		current_level += 1
		get_node("/root/EventBus").skill_level_up.emit(skill_id, current_level)
		# GP milestone check.
		if SkillMath.gp_milestone(current_level):
			var claimed: Array = claimed_gp_milestones.get(skill_id, [])
			if not claimed.has(current_level):
				claimed.append(current_level)
				claimed_gp_milestones[skill_id] = claimed
				growth_points += 1
				get_node("/root/EventBus").growth_points_changed.emit(growth_points)
		# Perk choice check via unlocks data.
		_check_perk_choice(skill_id, current_level)
	skills[skill_id] = {"level": current_level, "xp": new_xp}

## Checks data/skills/unlocks/<skill_id>.json for a perk_choice at this level
## and emits perk_choice_available if found and no perk from that choice is owned.
func _check_perk_choice(skill_id: String, level: int) -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var unlocks_data: Dictionary = registry.get_entry("skills", skill_id)
	for unlock_variant in (unlocks_data.get("unlocks", []) as Array):
		var unlock: Dictionary = unlock_variant
		if int(unlock.get("level", -1)) != level:
			continue
		if not unlock.has("perk_choice"):
			continue
		var choices: Array = unlock["perk_choice"]
		# Check if any choice is already owned.
		for choice_variant in choices:
			if perks.has(String(choice_variant)):
				return
		get_node("/root/EventBus").perk_choice_available.emit(skill_id, level, choices)

## Sets skill_id to target_level by walking each level, granting GP milestones
## and triggering perk choices for every level crossed. Respects the mentor cap
## (level > 6 blocked unless mentor_unlocked[skill_id] is true). If
## target_level < current_level, the skill is reset directly with no events.
## Used by the Mechanics Lab Set Level button.
func set_skill_level(skill_id: String, target_level: int) -> void:
	if not skills.has(skill_id):
		skills[skill_id] = {"level": 0, "xp": 0.0}
	var current_level: int = int((skills[skill_id] as Dictionary).get("level", 0))
	var registry: Node = get_node("/root/DataRegistry")
	var skills_data: Dictionary = registry.get_entry("skills", "skills")
	var max_level: int = int(skills_data.get("levels", {}).get("max", 10))
	target_level = clampi(target_level, 0, max_level)
	if target_level < current_level:
		skills[skill_id] = {"level": target_level, "xp": 0.0}
		return
	if target_level == current_level:
		return
	var is_mentor_unlocked: bool = bool(mentor_unlocked.get(skill_id, false))
	if not is_mentor_unlocked and target_level > SkillMath.MENTOR_REQUIRED_ABOVE:
		target_level = SkillMath.MENTOR_REQUIRED_ABOVE
	for lvl in range(current_level + 1, target_level + 1):
		get_node("/root/EventBus").skill_level_up.emit(skill_id, lvl)
		if SkillMath.gp_milestone(lvl):
			var claimed: Array = claimed_gp_milestones.get(skill_id, [])
			if not claimed.has(lvl):
				claimed.append(lvl)
				claimed_gp_milestones[skill_id] = claimed
				growth_points += 1
				get_node("/root/EventBus").growth_points_changed.emit(growth_points)
		_check_perk_choice(skill_id, lvl)
	skills[skill_id] = {"level": target_level, "xp": 0.0}

## Spends one Growth Point to raise stat_id by 1. Returns true on success.
func spend_growth_point(stat_id: String) -> bool:
	if growth_points <= 0:
		return false
	if not StatMath.can_spend_gp(get_stat(stat_id)):
		return false
	growth_points -= 1
	set_stat(stat_id, get_stat(stat_id) + 1)
	get_node("/root/EventBus").growth_points_changed.emit(growth_points)
	return true

## Adds perk_id to perks if not already owned and not blocked by exclusive_with.
## Returns true on success, false if already owned or exclusive conflict.
func add_perk(perk_id: String) -> bool:
	if perks.has(perk_id):
		return false
	var registry: Node = get_node("/root/DataRegistry")
	var perk_data: Dictionary = registry.get_entry("perks", perk_id)
	for excl_variant in (perk_data.get("exclusive_with", []) as Array):
		if perks.has(String(excl_variant)):
			return false
	perks.append(perk_id)
	return true

## Adds title_id to titles (idempotent).
func add_title(title_id: String) -> void:
	if not titles.has(title_id):
		titles.append(title_id)

## Returns a copy of the check log Array.
func get_check_log() -> Array:
	return check_log.duplicate(true)

## Returns is_new_game and resets it to false (one-shot consume; the gameplay
## scene's own _ready() calls this, Step 20).
func consume_new_game_flag() -> bool:
	var value: bool = is_new_game
	is_new_game = false
	return value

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
	completed_tutorial_steps = []
	rng_seed = 1
	roll_counter = 0
	_next_debt_number = 1
	stats = {}
	growth_points = 0
	skills = {}
	perks = []
	titles = []
	check_log = []
	claimed_gp_milestones = {}
	daily_action_counters = {}
	mentor_unlocked = {}
