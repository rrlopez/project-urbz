class_name DataValidator
extends RefCounted
## Pure, no-autoload validator for the data loaded by DataRegistry (data
## templates sections 9/10/11; objects per Step 3). Checks required fields,
## dangling references (items/locations/needs/text keys) and reports
## duplicate IDs recorded during indexing. Errors are plain strings shaped
## "res://data/<file>: <field>: <message>".

## Day types valid as a schedules key / replace_day_type value (data_templates.md section 0).
const DAY_TYPES: PackedStringArray = [
	"weekday", "weekend", "payday", "fiesta",
	"typhoon_warning", "typhoon_landfall", "election_week", "brownout",
]

## Effect keys with a live handler in EffectRunnerAutoload.
const KNOWN_EFFECT_KEYS: PackedStringArray = [
	"set_flag", "add_trust", "add_influence", "faction_delta", "city_delta", "give_item", "add_clue",
	"add_debt", "set_promise", "trait_delta", "add_memory", "start_quest", "set_quest_state",
	"relationship_delta", "add_schedule_override", "set_npc_state", "move_npc_home", "spawn_npc",
	"start_rumor", "unlock_service", "play_event",
]
## Effect keys stubbed in EffectRunnerAutoload.STUBBED_KEYS (duplicated here: this validator
## has no autoload access).
const STUBBED_EFFECT_KEYS: PackedStringArray = [
	"unlock_district", "add_skill_xp", "add_stat",
	"set_skill_level", "add_growth_points", "add_perk", "start_job", "promote_job",
	"quit_job", "fire_from_job", "add_job_performance", "add_title", "add_pesos",
]
## Valid `set_npc_state`/`npc_state` lifecycle states (data_templates.md section 1/2).
const NPC_STATES: PackedStringArray = ["active", "hidden", "relocated", "gone"]
## Valid `add_debt` direction values (data_templates.md section 1/2).
const DEBT_DIRECTIONS: PackedStringArray = ["owed_to_player", "owed_by_player"]
## Valid `add_debt` size values (data_templates.md section 2, data/rules/debt_sizes.json keys).
const DEBT_SIZES: PackedStringArray = ["small", "medium", "large"]
## Quest objective types the data templates (section 5) define.
const SCHEMA_OBJECTIVE_TYPES: PackedStringArray = [
	"go_to", "talk_to", "have_item", "choice", "wait_until", "use_object", "collect_clue", "survive_event", "persuade",
]
## Quest objective types QuestRunner (scripts/quests/quest_runner.gd) actually drives;
## the rest are schema-legal but print a push_warning, not a validation error.
const SUPPORTED_OBJECTIVE_TYPES: PackedStringArray = QuestLogic.SUPPORTED_OBJECTIVE_TYPES

## Validates the full index against sources (type/id -> file path) and
## text_keys (known localization keys). Returns all error strings found.
static func validate(index: Dictionary, sources: Dictionary, text_keys: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	_validate_items(index, sources, text_keys, errors)
	_validate_locations(index, sources, text_keys, errors)
	_validate_objects(index, sources, text_keys, errors)
	_validate_needs(index, sources, errors)
	_validate_npcs(index, sources, text_keys, errors)
	_validate_dialogue(index, sources, text_keys, errors)
	_validate_barks(index, sources, text_keys, errors)
	_validate_debt_sizes(index, sources, errors)
	_validate_traits_rules(index, sources, errors)
	_validate_quests(index, sources, text_keys, errors)
	_validate_world_rules(index, sources, text_keys, errors)
	_validate_vacancies_rules(index, sources, errors)
	_validate_rumors(index, sources, text_keys, errors)
	_validate_npc_discovery(index, sources, errors)
	_validate_events(index, sources, text_keys, errors)
	_validate_tutorial(index, sources, text_keys, errors)
	return errors

## Checks every entry under type "events" (data_templates.md section 13;
## systems/scripted-events.md): type is "scripted_event", location resolves
## against type "locations", time is HH:MM, participants a non-empty array
## resolving against type "npcs", outcomes a non-empty array whose last
## entry's `when` is empty/missing (the catch-all default) with known
## effects[], and trigger's `check`s carry fail_forward.
static func _validate_events(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var events: Dictionary = index.get("events", {})
	for event_id_variant in events.keys():
		var event_id: String = String(event_id_variant)
		var data: Dictionary = events[event_id_variant]
		var file: String = String(sources.get("events/%s" % event_id, "?"))
		if String(data.get("type", "")) != "scripted_event":
			errors.append("%s: type: must be 'scripted_event'" % file)
		_check_ref(file, "location", index, "locations", String(data.get("location", "")), errors)
		if not _is_hhmm(String(data.get("time", ""))):
			errors.append("%s: time: '%s' is not HH:MM" % [file, data.get("time", "")])
		var participants: Variant = data.get("participants")
		if not (participants is Array) or (participants as Array).is_empty():
			errors.append("%s: participants: missing or empty required field" % file)
		else:
			for participant_variant in (participants as Array):
				_check_ref(file, "participants", index, "npcs", String(participant_variant), errors)
		var outcomes: Variant = data.get("outcomes")
		if not (outcomes is Array) or (outcomes as Array).is_empty():
			errors.append("%s: outcomes: missing or empty required field" % file)
		else:
			var outcomes_list: Array = outcomes
			var last_outcome: Dictionary = outcomes_list[-1]
			var last_when: Variant = last_outcome.get("when")
			if last_when != null and not (last_when is Dictionary and (last_when as Dictionary).is_empty()):
				errors.append("%s: outcomes: last outcome's 'when' must be empty (the catch-all default)" % file)
			for i in range(outcomes_list.size()):
				var outcome: Dictionary = outcomes_list[i]
				if String(outcome.get("id", "")).is_empty():
					errors.append("%s: outcomes[%d]: missing required field 'id'" % [file, i])
				if not (outcome.get("effects") is Array):
					errors.append("%s: outcomes[%d].effects: missing required field (array)" % [file, i])
				else:
					_validate_effects_array(file, "outcomes[%d].effects" % i, outcome["effects"], index, text_keys, errors)
		_validate_check_fail_forward(file, "trigger", data.get("trigger"), errors)

## Checks the "tutorial" entry (data/tutorial/tutorial_steps.json,
## data_templates.md section 19): `steps` a non-empty array of unique
## snake_case `id`s, `text_key` resolving, `complete_on` exactly one of
## `{"input": true}` / `{"event": "<name>"}`, `glyph_action` (if present) a
## known InputMap action.
static func _validate_tutorial(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var tutorial: Dictionary = index.get("tutorial", {})
	if not tutorial.has("tutorial_steps"):
		return
	var data: Dictionary = tutorial["tutorial_steps"]
	var file: String = String(sources.get("tutorial/tutorial_steps", "?"))
	var steps: Variant = data.get("steps")
	if not (steps is Array) or (steps as Array).is_empty():
		errors.append("%s: steps: missing or empty required field" % file)
		return
	var seen_ids: Dictionary = {}
	for step_variant in (steps as Array):
		var step: Dictionary = step_variant
		var step_id: String = String(step.get("id", ""))
		if step_id.is_empty() or not _is_snake_case(step_id):
			errors.append("%s: steps: id '%s' is missing or not snake_case" % [file, step_id])
		elif seen_ids.has(step_id):
			errors.append("%s: steps: duplicate step id '%s'" % [file, step_id])
		else:
			seen_ids[step_id] = true
		_require(file, step, "text_key", "String", errors)
		_check_text_key(file, "steps.%s.text_key" % step_id, String(step.get("text_key", "")), text_keys, errors)
		var glyph_action: String = String(step.get("glyph_action", ""))
		if not glyph_action.is_empty() and not InputMap.has_action(glyph_action):
			errors.append("%s: steps.%s.glyph_action: '%s' is not a known InputMap action" % [file, step_id, glyph_action])
		var complete_on: Variant = step.get("complete_on")
		if not (complete_on is Dictionary) or (complete_on as Dictionary).is_empty():
			errors.append("%s: steps.%s.complete_on: missing required field" % [file, step_id])
			continue
		var complete_dict: Dictionary = complete_on
		var has_input: bool = complete_dict.has("input")
		var has_event: bool = complete_dict.has("event")
		if has_input == has_event:
			errors.append("%s: steps.%s.complete_on: must have exactly one of input/event" % [file, step_id])

## Valid rumor `channels` keys (data_templates.md section 14 example: gossip/radio/social_media).
const RUMOR_CHANNEL_IDS: PackedStringArray = ["gossip", "radio", "social_media"]

## Checks every entry under type "rumors" (data_templates.md section 14):
## required text_key (resolving), spread_rate a number, channels keys a subset
## of RUMOR_CHANNEL_IDS with numeric weights, effects_when_believed a valid
## effects array, can_be_corrected_by (if present) an array of strings.
static func _validate_rumors(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var rumors: Dictionary = index.get("rumors", {})
	for rumor_id in rumors.keys():
		var data: Dictionary = rumors[rumor_id]
		var file: String = String(sources.get("rumors/%s" % rumor_id, "?"))
		_require(file, data, "text_key", "String", errors)
		_check_text_key(file, "text_key", String(data.get("text_key", "")), text_keys, errors)
		if not (data.get("spread_rate") is int or data.get("spread_rate") is float):
			errors.append("%s: spread_rate: missing or not a number" % file)
		var channels: Variant = data.get("channels")
		if not (channels is Dictionary) or (channels as Dictionary).is_empty():
			errors.append("%s: channels: missing or empty required field" % file)
		else:
			for channel_id_variant in (channels as Dictionary).keys():
				var channel_id: String = String(channel_id_variant)
				if not RUMOR_CHANNEL_IDS.has(channel_id):
					errors.append("%s: channels: '%s' is not one of %s" % [file, channel_id, RUMOR_CHANNEL_IDS])
				var weight: Variant = (channels as Dictionary)[channel_id_variant]
				if not (weight is int or weight is float):
					errors.append("%s: channels.%s: must be a number" % [file, channel_id])
		if not (data.get("effects_when_believed") is Array):
			errors.append("%s: effects_when_believed: missing required field (array)" % file)
		else:
			_validate_effects_array(file, "effects_when_believed", data["effects_when_believed"], index, text_keys, errors)
		if data.has("can_be_corrected_by") and not (data["can_be_corrected_by"] is Array):
			errors.append("%s: can_be_corrected_by: must be an array" % file)

## Checks every npc's `discovery`/`unlock_on_favor`/`services` fields
## (data_templates.md section 3.1): discovery.locations resolve against type
## "locations"; unlock_on_favor.quest resolves against type "quests";
## services[].id unique per npc and stops[] resolve against type "locations".
static func _validate_npc_discovery(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
	var npcs: Dictionary = index.get("npcs", {})
	for npc_id in npcs.keys():
		var data: Dictionary = npcs[npc_id]
		var file: String = String(sources.get("npcs/%s" % npc_id, "?"))
		var discovery: Variant = data.get("discovery")
		if discovery is Dictionary:
			for location_variant in (discovery as Dictionary).get("locations", []):
				_check_ref(file, "discovery.locations", index, "locations", String(location_variant), errors)
		var unlock_on_favor: Variant = data.get("unlock_on_favor")
		if unlock_on_favor is Dictionary:
			var quest_id: String = String((unlock_on_favor as Dictionary).get("quest", ""))
			if not quest_id.is_empty() and not index.get("quests", {}).has(quest_id):
				errors.append("%s: unlock_on_favor.quest: '%s' not found in quests" % [file, quest_id])
		var services: Variant = data.get("services")
		if services is Array:
			var seen_ids: Dictionary = {}
			for service_variant in (services as Array):
				var service: Dictionary = service_variant
				var service_id: String = String(service.get("id", ""))
				if service_id.is_empty():
					errors.append("%s: services: missing required field 'id'" % file)
				elif seen_ids.has(service_id):
					errors.append("%s: services: duplicate service id '%s'" % [file, service_id])
				else:
					seen_ids[service_id] = true
				for stop_variant in service.get("stops", []):
					_check_ref(file, "services.%s.stops" % service_id, index, "locations", String(stop_variant), errors)

## Checks data/rules/traits.json (data_templates.md section 4): traits[].id
## unique, effects[].trait refs a known trait id, effects[].gte in 0..1.
static func _validate_traits_rules(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
	var rules: Dictionary = index.get("rules", {})
	if not rules.has("traits"):
		return
	var data: Dictionary = rules["traits"]
	var file: String = String(sources.get("rules/traits", "?"))
	var trait_ids: Array = _known_trait_ids(index)
	var traits_list: Variant = data.get("traits")
	if not (traits_list is Array) or (traits_list as Array).is_empty():
		errors.append("%s: traits: missing or empty required field" % file)
	else:
		var seen: Dictionary = {}
		for trait_variant in (traits_list as Array):
			var trait_entry: Dictionary = trait_variant
			var trait_id: String = String(trait_entry.get("id", ""))
			if trait_id.is_empty():
				errors.append("%s: traits: missing required field 'id'" % file)
			elif seen.has(trait_id):
				errors.append("%s: traits: duplicate trait id '%s'" % [file, trait_id])
			else:
				seen[trait_id] = true
	for effect_variant in data.get("effects", []):
		var effect: Dictionary = effect_variant
		var trait_id: String = String(effect.get("trait", ""))
		if not trait_ids.has(trait_id):
			errors.append("%s: effects: trait '%s' not found in traits" % [file, trait_id])
		var gte: Variant = effect.get("gte")
		if not (gte is float or gte is int) or float(gte) < 0.0 or float(gte) > 1.0:
			errors.append("%s: effects: gte '%s' must be in 0..1" % [file, gte])

## Returns every traits[].id declared in data/rules/traits.json (empty if not loaded).
static func _known_trait_ids(index: Dictionary) -> Array:
	var ids: Array = []
	var traits_data: Dictionary = index.get("rules", {}).get("traits", {})
	for trait_variant in traits_data.get("traits", []):
		var trait_entry: Dictionary = trait_variant
		if trait_entry.has("id"):
			ids.append(String(trait_entry["id"]))
	return ids

## Checks an `npc_trait`/`memory` condition reference ({"npc", "trait"} or
## {"npc", "tag"}) recursively through all/any/not combinators: npc must
## resolve against type "npcs"; trait must be a known trait id; memory tag
## must be declared in the npc's `memory_tags`.
static func _validate_condition_trait_refs(file: String, field_prefix: String, cond: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if cond == null:
		return
	if cond is Array:
		for entry in (cond as Array):
			_validate_condition_trait_refs(file, field_prefix, entry, index, errors)
		return
	if not (cond is Dictionary):
		return
	var dict: Dictionary = cond
	for key_variant in dict.keys():
		var key: String = String(key_variant)
		match key:
			"all", "any", "not":
				_validate_condition_trait_refs(file, field_prefix, dict[key_variant], index, errors)
			"npc_trait":
				_validate_npc_trait_ref(file, "%s.npc_trait" % field_prefix, dict[key_variant] as Dictionary, index, errors)
			"memory":
				_validate_memory_ref(file, "%s.memory" % field_prefix, dict[key_variant] as Dictionary, index, errors)

## Checks one `npc_trait` payload: npc resolves, trait is known.
static func _validate_npc_trait_ref(file: String, field_prefix: String, payload: Dictionary, index: Dictionary, errors: PackedStringArray) -> void:
	var npc: String = String(payload.get("npc", ""))
	_check_ref(file, "%s.npc" % field_prefix, index, "npcs", npc, errors)
	var trait_id: String = String(payload.get("trait", ""))
	if not _known_trait_ids(index).has(trait_id):
		errors.append("%s: %s.trait: '%s' not found in traits" % [file, field_prefix, trait_id])

## Checks one `memory` payload: npc resolves, tag is declared in that npc's `memory_tags`.
static func _validate_memory_ref(file: String, field_prefix: String, payload: Dictionary, index: Dictionary, errors: PackedStringArray) -> void:
	var npc: String = String(payload.get("npc", ""))
	_check_ref(file, "%s.npc" % field_prefix, index, "npcs", npc, errors)
	var tag: String = String(payload.get("tag", ""))
	_check_memory_tag(file, "%s.tag" % field_prefix, index, npc, tag, errors)

## Checks a `trait_delta` effect payload: npc resolves, trait is known.
static func _validate_trait_delta_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	_validate_npc_trait_ref(file, field_prefix, payload as Dictionary, index, errors)

## Checks an `add_memory` effect payload: npc resolves, tag is declared in that npc's `memory_tags`.
static func _validate_add_memory_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	_validate_memory_ref(file, field_prefix, payload as Dictionary, index, errors)

## Appends an error if tag is not present in npcs[npc].memory_tags.
static func _check_memory_tag(file: String, field: String, index: Dictionary, npc: String, tag: String, errors: PackedStringArray) -> void:
	var npc_data: Dictionary = index.get("npcs", {}).get(npc, {})
	var tags: Array = npc_data.get("memory_tags", [])
	if not tags.has(tag):
		errors.append("%s: %s: memory tag '%s' not declared in npc '%s' memory_tags" % [file, field, tag, npc])

## Checks every entry under type "quests" (data_templates.md section 5): webs
## (type "web") via _validate_web, quest_nodes (type "quest_node") via
## _validate_quest_node; any other/missing type is an error.
static func _validate_quests(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var quests: Dictionary = index.get("quests", {})
	for quest_id_variant in quests.keys():
		var quest_id: String = String(quest_id_variant)
		var data: Dictionary = quests[quest_id_variant]
		var file: String = String(sources.get("quests/%s" % quest_id, "?"))
		var quest_type: String = String(data.get("type", ""))
		if quest_type == "web":
			_validate_web(file, data, quests, errors)
		elif quest_type == "quest_node":
			_validate_quest_node(file, data, index, text_keys, errors)
		elif quest_type == "side_quest":
			_validate_side_quest(file, data, index, quests, text_keys, errors)
		else:
			errors.append("%s: type: '%s' is not 'web', 'quest_node' or 'side_quest'" % [file, quest_type])

## Checks a web entry (data_templates.md section 5): required title_key/goal,
## nodes[] each resolve to a known quest_node, min_nodes_to_clear a positive
## int, and prints (push_warning, non-blocking) any QuestLogic.web_route_warnings.
static func _validate_web(file: String, data: Dictionary, quests: Dictionary, errors: PackedStringArray) -> void:
	_require(file, data, "title_key", "String", errors)
	_require(file, data, "goal", "String", errors)
	var nodes_variant: Variant = data.get("nodes")
	if not (nodes_variant is Array) or (nodes_variant as Array).is_empty():
		errors.append("%s: nodes: missing or empty required field" % file)
		return
	var node_dicts: Array = []
	for node_id_variant in (nodes_variant as Array):
		var node_id: String = String(node_id_variant)
		if not quests.has(node_id) or String((quests[node_id] as Dictionary).get("type", "")) != "quest_node":
			errors.append("%s: nodes: '%s' not found as a quest_node" % [file, node_id])
		else:
			node_dicts.append(quests[node_id])
	var min_nodes: Variant = data.get("min_nodes_to_clear")
	if not (min_nodes is int or min_nodes is float) or int(min_nodes) < 1:
		errors.append("%s: min_nodes_to_clear: must be a positive int" % file)
	for warning in QuestLogic.web_route_warnings(data, node_dicts):
		push_warning("[DataValidator] %s: %s" % [file, warning])

## Checks a quest_node entry (data_templates.md section 5): required
## route_type/district/title_key (resolving), non-empty objectives[] (see
## _validate_objective), delivers.{clue,suspense,comedy}, on_complete[]
## effects, timers[] (see _validate_timer), unlocks[] (unknown targets warn,
## Decision 4), and requires' `check` conditions all carry fail_forward.
static func _validate_quest_node(file: String, data: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	_require(file, data, "route_type", "String", errors)
	_require(file, data, "district", "String", errors)
	_require(file, data, "title_key", "String", errors)
	_check_text_key(file, "title_key", String(data.get("title_key", "")), text_keys, errors)
	var objectives_variant: Variant = data.get("objectives")
	if not (objectives_variant is Array) or (objectives_variant as Array).is_empty():
		errors.append("%s: objectives: missing or empty required field" % file)
	else:
		var seen_ids: Dictionary = {}
		for objective_variant in (objectives_variant as Array):
			_validate_objective(file, objective_variant as Dictionary, index, text_keys, seen_ids, errors)
	var delivers: Variant = data.get("delivers")
	if not (delivers is Dictionary):
		errors.append("%s: delivers: missing required field" % file)
	else:
		for key in ["clue", "suspense", "comedy"]:
			if String((delivers as Dictionary).get(key, "")).is_empty():
				errors.append("%s: delivers.%s: missing required field" % [file, key])
	if not (data.get("on_complete") is Array):
		errors.append("%s: on_complete: missing required field (array)" % file)
	else:
		_validate_effects_array(file, "on_complete", data["on_complete"], index, text_keys, errors)
	for timer_variant in data.get("timers", []):
		_validate_timer(file, timer_variant as Dictionary, index, text_keys, errors)
	for unlock_variant in data.get("unlocks", []):
		var target_id: String = String(unlock_variant)
		if not index.get("quests", {}).has(target_id):
			push_warning("[DataValidator] %s: unlocks: '%s' not found in quests" % [file, target_id])
	_validate_check_fail_forward(file, "requires", data.get("requires"), errors)

## Checks a side_quest entry (data_templates.md section 6): required
## giver/title_key/setup_key/comedy_beat_key (title_key/setup_key/comedy_beat_key
## resolving in text_keys), giver/actors/location resolve against npcs/locations,
## reveal.id + reveal.clue_text_key (resolving), a non-empty solutions[] with
## unique ids (each solution's effects checked via _validate_effects_array, and
## any `add_schedule_override` payload's npc+override_id resolve against that
## NPC's own schedule_overrides), fail_state.followup_quest (if present,
## unknown target warns rather than errors, same as a quest_node's `unlocks`),
## and any `check` nested in available_when/solution.requires carries fail_forward.
static func _validate_side_quest(file: String, data: Dictionary, index: Dictionary, quests: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	_require(file, data, "giver", "String", errors)
	_require(file, data, "title_key", "String", errors)
	_require(file, data, "setup_key", "String", errors)
	_require(file, data, "comedy_beat_key", "String", errors)
	_check_text_key(file, "title_key", String(data.get("title_key", "")), text_keys, errors)
	_check_text_key(file, "setup_key", String(data.get("setup_key", "")), text_keys, errors)
	_check_text_key(file, "comedy_beat_key", String(data.get("comedy_beat_key", "")), text_keys, errors)
	if data.get("giver") is String:
		_check_ref(file, "giver", index, "npcs", String(data["giver"]), errors)
	for actor_variant in data.get("actors", []):
		_check_ref(file, "actors", index, "npcs", String(actor_variant), errors)
	if data.has("location"):
		_check_ref(file, "location", index, "locations", String(data["location"]), errors)
	var reveal: Variant = data.get("reveal")
	if not (reveal is Dictionary):
		errors.append("%s: reveal: missing required field" % file)
	else:
		var reveal_dict: Dictionary = reveal
		_require(file, reveal_dict, "id", "String", errors)
		_require(file, reveal_dict, "clue_text_key", "String", errors)
		_check_text_key(file, "reveal.clue_text_key", String(reveal_dict.get("clue_text_key", "")), text_keys, errors)
	var solutions_variant: Variant = data.get("solutions")
	if not (solutions_variant is Array) or (solutions_variant as Array).is_empty():
		errors.append("%s: solutions: missing or empty required field" % file)
	else:
		var seen_ids: Dictionary = {}
		for solution_variant in (solutions_variant as Array):
			_validate_side_quest_solution(file, solution_variant as Dictionary, index, text_keys, seen_ids, errors)
	var fail_state: Variant = data.get("fail_state")
	if fail_state is Dictionary and (fail_state as Dictionary).has("followup_quest"):
		var followup_id: String = String((fail_state as Dictionary)["followup_quest"])
		if not quests.has(followup_id):
			push_warning("[DataValidator] %s: fail_state.followup_quest: '%s' not found in quests" % [file, followup_id])
	_validate_check_fail_forward(file, "available_when", data.get("available_when"), errors)

## Checks one solutions[] entry: unique non-empty id, label_key (resolving),
## effects[] (see _validate_effects_array, plus add_schedule_override payload
## checks), and `requires`'s `check` conditions all carry fail_forward.
static func _validate_side_quest_solution(file: String, solution: Dictionary, index: Dictionary, text_keys: Dictionary, seen_ids: Dictionary, errors: PackedStringArray) -> void:
	var solution_id: String = String(solution.get("id", ""))
	if solution_id.is_empty():
		errors.append("%s: solutions: missing required field 'id'" % file)
	elif seen_ids.has(solution_id):
		errors.append("%s: solutions: duplicate solution id '%s'" % [file, solution_id])
	else:
		seen_ids[solution_id] = true
	_require(file, solution, "label_key", "String", errors)
	_check_text_key(file, "solutions.%s.label_key" % solution_id, String(solution.get("label_key", "")), text_keys, errors)
	if not (solution.get("effects") is Array):
		errors.append("%s: solutions.%s.effects: missing required field (array)" % [file, solution_id])
	else:
		_validate_effects_array(file, "solutions.%s.effects" % solution_id, solution["effects"], index, text_keys, errors)
		for effect_variant in (solution["effects"] as Array):
			if not (effect_variant is Dictionary) or (effect_variant as Dictionary).is_empty():
				continue
			var effect: Dictionary = effect_variant
			if String(effect.keys()[0]) == "add_schedule_override":
				_validate_add_schedule_override_payload(file, "solutions.%s.effects.add_schedule_override" % solution_id, effect["add_schedule_override"], index, errors)
	_validate_check_fail_forward(file, "solutions.%s.requires" % solution_id, solution.get("requires"), errors)

## Checks an `add_schedule_override` effect payload: npc resolves against type
## "npcs", and override_id matches one of that NPC's own `schedule_overrides[].id`.
static func _validate_add_schedule_override_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var payload_dict: Dictionary = payload
	var npc: String = String(payload_dict.get("npc", ""))
	_check_ref(file, "%s.npc" % field_prefix, index, "npcs", npc, errors)
	var override_id: String = String(payload_dict.get("override_id", ""))
	var npc_data: Dictionary = index.get("npcs", {}).get(npc, {})
	var found: bool = false
	for override_variant in npc_data.get("schedule_overrides", []):
		if String((override_variant as Dictionary).get("id", "")) == override_id:
			found = true
			break
	if not found:
		errors.append("%s: %s.override_id: '%s' not found on npc '%s' schedule_overrides" % [file, field_prefix, override_id, npc])

## Checks one objectives[] entry: unique non-empty id, type in
## SCHEMA_OBJECTIVE_TYPES (unsupported-but-legal types warn, not error; any
## other value errors), per-type required fields (go_to's location/talk_to's
## npc resolve against locations/npcs; have_item needs item; choice needs a
## non-empty options[]; wait_until needs a positive int days; use_object needs
## object_id), and label_key (if present) resolves in text_keys.
static func _validate_objective(file: String, obj: Dictionary, index: Dictionary, text_keys: Dictionary, seen_ids: Dictionary, errors: PackedStringArray) -> void:
	var obj_id: String = String(obj.get("id", ""))
	if obj_id.is_empty():
		errors.append("%s: objectives: missing required field 'id'" % file)
	elif seen_ids.has(obj_id):
		errors.append("%s: objectives: duplicate objective id '%s'" % [file, obj_id])
	else:
		seen_ids[obj_id] = true
	var obj_type: String = String(obj.get("type", ""))
	if not SCHEMA_OBJECTIVE_TYPES.has(obj_type):
		errors.append("%s: objectives.%s: unknown objective type '%s'" % [file, obj_id, obj_type])
	elif not SUPPORTED_OBJECTIVE_TYPES.has(obj_type):
		push_warning("[DataValidator] %s: objectives.%s: type '%s' is not yet supported by QuestRunner" % [file, obj_id, obj_type])
	match obj_type:
		"go_to":
			_check_ref(file, "objectives.%s.location" % obj_id, index, "locations", String(obj.get("location", "")), errors)
		"talk_to":
			_check_ref(file, "objectives.%s.npc" % obj_id, index, "npcs", String(obj.get("npc", "")), errors)
		"have_item":
			if String(obj.get("item", "")).is_empty():
				errors.append("%s: objectives.%s.item: missing required field" % [file, obj_id])
		"choice":
			if not (obj.get("options") is Array) or (obj.get("options") as Array).is_empty():
				errors.append("%s: objectives.%s.options: missing or empty required field" % [file, obj_id])
		"wait_until":
			if not (obj.get("days") is int or obj.get("days") is float) or int(obj.get("days", 0)) <= 0:
				errors.append("%s: objectives.%s.days: must be a positive int" % [file, obj_id])
		"use_object":
			if String(obj.get("object_id", "")).is_empty():
				errors.append("%s: objectives.%s.object_id: missing required field" % [file, obj_id])
	if obj.has("label_key"):
		_check_text_key(file, "objectives.%s.label_key" % obj_id, String(obj.get("label_key", "")), text_keys, errors)

## Checks one timers[] entry (data_templates.md section 5): required id,
## positive int days, and on_expire[] effects.
static func _validate_timer(file: String, timer: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	_require(file, timer, "id", "String", errors)
	var timer_id: String = String(timer.get("id", ""))
	if not (timer.get("days") is int or timer.get("days") is float) or int(timer.get("days", 0)) <= 0:
		errors.append("%s: timers.%s.days: must be a positive int" % [file, timer_id])
	if not (timer.get("on_expire") is Array):
		errors.append("%s: timers.%s.on_expire: missing required field (array)" % [file, timer_id])
	else:
		_validate_effects_array(file, "timers.%s.on_expire" % timer_id, timer["on_expire"], index, text_keys, errors)

## Checks an effects[] array (data_templates.md section 2): every entry's key
## is known or stubbed, with add_debt/trait_delta/add_memory/set_npc_state/
## move_npc_home/spawn_npc payloads checked further (same per-key checks as
## _validate_dialogue_choice).
static func _validate_effects_array(file: String, field_prefix: String, effects: Array, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	for effect_variant in effects:
		if not (effect_variant is Dictionary) or (effect_variant as Dictionary).is_empty():
			continue
		var effect: Dictionary = effect_variant
		var key: String = String(effect.keys()[0])
		if not KNOWN_EFFECT_KEYS.has(key) and not STUBBED_EFFECT_KEYS.has(key):
			errors.append("%s: %s: unknown effect key '%s'" % [file, field_prefix, key])
		if key == "add_debt":
			_validate_add_debt_payload(file, "%s.add_debt" % field_prefix, effect["add_debt"], index, text_keys, errors)
		if key == "trait_delta":
			_validate_trait_delta_payload(file, "%s.trait_delta" % field_prefix, effect["trait_delta"], index, errors)
		if key == "add_memory":
			_validate_add_memory_payload(file, "%s.add_memory" % field_prefix, effect["add_memory"], index, errors)
		if key == "set_npc_state":
			_validate_set_npc_state_payload(file, "%s.set_npc_state" % field_prefix, effect["set_npc_state"], index, errors)
		if key == "move_npc_home":
			_validate_move_npc_home_payload(file, "%s.move_npc_home" % field_prefix, effect["move_npc_home"], index, errors)
		if key == "spawn_npc":
			_check_ref(file, "%s.spawn_npc" % field_prefix, index, "npcs", String(effect["spawn_npc"]), errors)

## Checks a `set_npc_state` effect payload (data_templates.md section 2): npc
## resolves against type "npcs", state is one of NPC_STATES, until_flag (if
## present) is a String.
static func _validate_set_npc_state_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var payload_dict: Dictionary = payload
	_check_ref(file, "%s.npc" % field_prefix, index, "npcs", String(payload_dict.get("npc", "")), errors)
	var state: String = String(payload_dict.get("state", ""))
	if not NPC_STATES.has(state):
		errors.append("%s: %s.state: '%s' is not one of %s" % [file, field_prefix, state, NPC_STATES])

## Checks a `move_npc_home` effect payload (data_templates.md section 2): npc
## resolves against type "npcs", location resolves against type "locations".
static func _validate_move_npc_home_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var payload_dict: Dictionary = payload
	_check_ref(file, "%s.npc" % field_prefix, index, "npcs", String(payload_dict.get("npc", "")), errors)
	_check_ref(file, "%s.location" % field_prefix, index, "locations", String(payload_dict.get("location", "")), errors)

## Recursively checks every `check` condition nested in cond (through
## all/any/not) for a `fail_forward` field (.claude/rules/data-json.md: "every
## check has fail_forward").
static func _validate_check_fail_forward(file: String, field_prefix: String, cond: Variant, errors: PackedStringArray) -> void:
	if cond == null:
		return
	if cond is Array:
		for entry in (cond as Array):
			_validate_check_fail_forward(file, field_prefix, entry, errors)
		return
	if not (cond is Dictionary):
		return
	var dict: Dictionary = cond
	for key_variant in dict.keys():
		var key: String = String(key_variant)
		match key:
			"all", "any", "not":
				_validate_check_fail_forward(file, field_prefix, dict[key_variant], errors)
			"check":
				var check: Dictionary = dict[key_variant] as Dictionary
				if not check.has("fail_forward"):
					errors.append("%s: %s.check: missing required field 'fail_forward'" % [file, field_prefix])

## Checks every entry under type "items": required id/name_key/type/stackable/
## value_pesos, name_key must resolve in text_keys, need_delta.need in
## effects_on_use must resolve against type "needs".
static func _validate_items(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var items: Dictionary = index.get("items", {})
	for item_id in items.keys():
		var data: Dictionary = items[item_id]
		var file: String = String(sources.get("items/%s" % item_id, "?"))
		_require(file, data, "id", "String", errors)
		_require(file, data, "name_key", "String", errors)
		_require(file, data, "type", "String", errors)
		_require(file, data, "stackable", "bool", errors)
		_require(file, data, "value_pesos", "int", errors)
		_check_text_key(file, "name_key", String(data.get("name_key", "")), text_keys, errors)
		for effect_variant in data.get("effects_on_use", []):
			var effect: Dictionary = effect_variant
			var need_delta: Dictionary = effect.get("need_delta", {})
			if need_delta.has("need"):
				_check_ref(file, "effects_on_use.need_delta.need", index, "needs", String(need_delta["need"]), errors)

## Checks every entry under type "locations": required id/name_key/tags/
## anchors, name_key must resolve in text_keys, anchors non-empty with unique
## snake_case names. Scene paths are not checked (Open Q1: placeholder paths
## are acceptable).
static func _validate_locations(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var locations: Dictionary = index.get("locations", {})
	for location_id in locations.keys():
		var data: Dictionary = locations[location_id]
		if data.has("locations"):
			continue # district-file wrapper (id = file stem); its entries are indexed and validated separately
		var file: String = String(sources.get("locations/%s" % location_id, "?"))
		_require(file, data, "id", "String", errors)
		_require(file, data, "name_key", "String", errors)
		_require(file, data, "tags", "Array", errors)
		_require(file, data, "anchors", "Array", errors)
		_check_text_key(file, "name_key", String(data.get("name_key", "")), text_keys, errors)
		if data.get("anchors") is Array:
			_validate_anchors(file, data["anchors"], errors)

## Checks every entry under type "objects" (data_templates.md section 11):
## required id/name_key/actions[].id/label_key/duration_min, label_key must
## resolve in text_keys, needs[].need in each action must resolve against
## type "needs".
static func _validate_objects(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var objects: Dictionary = index.get("objects", {})
	for object_id in objects.keys():
		var data: Dictionary = objects[object_id]
		var file: String = String(sources.get("objects/%s" % object_id, "?"))
		_require(file, data, "id", "String", errors)
		_require(file, data, "name_key", "String", errors)
		_check_text_key(file, "name_key", String(data.get("name_key", "")), text_keys, errors)
		var actions: Variant = data.get("actions")
		if not (actions is Array) or (actions as Array).is_empty():
			errors.append("%s: actions: missing or empty required field" % file)
			continue
		for action_variant in actions:
			var action: Dictionary = action_variant
			_require(file, action, "id", "String", errors)
			_require(file, action, "label_key", "String", errors)
			_require(file, action, "duration_min", "int", errors)
			_check_text_key(file, "actions.label_key", String(action.get("label_key", "")), text_keys, errors)
			for need_variant in action.get("needs", []):
				var need_entry: Dictionary = need_variant
				if need_entry.has("need"):
					_check_ref(file, "actions.needs.need", index, "needs", String(need_entry["need"]), errors)
			var skill_xp: Variant = action.get("skill_xp")
			if skill_xp != null and not (skill_xp is Dictionary):
				errors.append("%s: actions.skill_xp: must be an object" % file)

## Checks data/rules/needs.json (file stem "needs"): required needs[].id,
## start, critical, decay_per_hour.
static func _validate_needs(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
	var rules: Dictionary = index.get("rules", {})
	if not rules.has("needs"):
		return
	var data: Dictionary = rules["needs"]
	var file: String = String(sources.get("rules/needs", "?"))
	var needs: Variant = data.get("needs")
	if not (needs is Array):
		errors.append("%s: needs: missing or empty required field" % file)
		return
	for need_variant in needs:
		var need: Dictionary = need_variant
		_require(file, need, "id", "String", errors)
		_require(file, need, "start", "int", errors)
		_require(file, need, "critical", "int", errors)
		_require(file, need, "decay_per_hour", "int", errors)

## Checks every entry under type "npcs" (data_templates.md section 3): id
## matches the file stem and is snake_case, required display_name/tier/
## faction/home_location (home_location must resolve against type
## "locations"), schedules keyed by a known day type with valid blocks,
## schedule_overrides (id unique per NPC, int priority, exactly one of
## add_blocks / (replace_day_type + blocks), add_blocks entries need
## day_type), starting_state (if present, one of NPC_STATES), absence_bark_key
## (if present, resolves in text_keys), life_events (see _validate_life_events)
## and vacancy_role/replacement_pool (see _validate_vacancy_fields).
static func _validate_npcs(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var npcs: Dictionary = index.get("npcs", {})
	for npc_id in npcs.keys():
		var data: Dictionary = npcs[npc_id]
		var file: String = String(sources.get("npcs/%s" % npc_id, "?"))
		var expected_id: String = file.get_file().get_basename()
		if file != "?" and String(npc_id) != expected_id:
			errors.append("%s: id: '%s' does not match filename '%s'" % [file, npc_id, expected_id])
		if not _is_snake_case(String(npc_id)):
			errors.append("%s: id: '%s' is not snake_case" % [file, npc_id])
		_require(file, data, "display_name", "String", errors)
		_require(file, data, "tier", "String", errors)
		_require(file, data, "faction", "String", errors)
		_require(file, data, "home_location", "String", errors)
		if data.get("home_location") is String:
			_check_ref(file, "home_location", index, "locations", String(data["home_location"]), errors)
		_validate_npc_traits(file, data, index, errors)
		var schedules: Variant = data.get("schedules")
		if schedules is Dictionary:
			for day_type_variant in (schedules as Dictionary).keys():
				var day_type: String = String(day_type_variant)
				if not DAY_TYPES.has(day_type):
					errors.append("%s: schedules: '%s' is not a known day type" % [file, day_type])
				_validate_blocks(file, "schedules.%s" % day_type, (schedules as Dictionary)[day_type_variant], index, errors)
		var overrides: Variant = data.get("schedule_overrides")
		if overrides is Array:
			_validate_overrides(file, overrides as Array, index, errors)
		if data.has("starting_state") and not NPC_STATES.has(String(data["starting_state"])):
			errors.append("%s: starting_state: '%s' is not one of %s" % [file, data["starting_state"], NPC_STATES])
		if data.has("absence_bark_key"):
			_check_text_key(file, "absence_bark_key", String(data["absence_bark_key"]), text_keys, errors)
		_validate_life_events(file, data, index, text_keys, errors)
		_validate_vacancy_fields(file, data, index, errors)

## Checks an NPC's `life_events` field (data_templates.md section 3): each
## entry has a unique-per-npc id, and its effects[]/return_effects[] (if
## present) are valid effects arrays (_validate_effects_array).
static func _validate_life_events(file: String, data: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var life_events: Variant = data.get("life_events")
	if not (life_events is Array):
		return
	var seen_ids: Dictionary = {}
	for event_variant in (life_events as Array):
		if not (event_variant is Dictionary):
			errors.append("%s: life_events: each entry must be an object" % file)
			continue
		var event: Dictionary = event_variant
		var event_id: String = String(event.get("id", ""))
		if event_id.is_empty():
			errors.append("%s: life_events: missing required field 'id'" % file)
		elif seen_ids.has(event_id):
			errors.append("%s: life_events: duplicate event id '%s'" % [file, event_id])
		else:
			seen_ids[event_id] = true
		if event.get("effects") is Array:
			_validate_effects_array(file, "life_events.%s.effects" % event_id, event["effects"], index, text_keys, errors)
		if event.get("return_effects") is Array:
			_validate_effects_array(file, "life_events.%s.return_effects" % event_id, event["return_effects"], index, text_keys, errors)

## Checks an NPC's `vacancy_role`/`replacement_pool` fields (data_templates.md
## section 3): replacement_pool entries resolve against type "npcs".
static func _validate_vacancy_fields(file: String, data: Dictionary, index: Dictionary, errors: PackedStringArray) -> void:
	for replacement_variant in data.get("replacement_pool", []):
		_check_ref(file, "replacement_pool", index, "npcs", String(replacement_variant), errors)

## Checks data/rules/world_rules.json (data_templates.md section 13): rules[]
## unique non-empty ids, cooldown_days (if present) an int >= 0, once (if
## present) a bool, effects[] valid, and `when` conditions' `check`s carry
## fail_forward.
static func _validate_world_rules(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var rules_bucket: Dictionary = index.get("rules", {})
	if not rules_bucket.has("world_rules"):
		return
	var data: Dictionary = rules_bucket["world_rules"]
	var file: String = String(sources.get("rules/world_rules", "?"))
	var rules_list: Variant = data.get("rules")
	if not (rules_list is Array) or (rules_list as Array).is_empty():
		errors.append("%s: rules: missing or empty required field" % file)
		return
	var seen_ids: Dictionary = {}
	for rule_variant in (rules_list as Array):
		var rule: Dictionary = rule_variant
		var rule_id: String = String(rule.get("id", ""))
		if rule_id.is_empty():
			errors.append("%s: rules: missing required field 'id'" % file)
		elif seen_ids.has(rule_id):
			errors.append("%s: rules: duplicate rule id '%s'" % [file, rule_id])
		else:
			seen_ids[rule_id] = true
		if rule.has("cooldown_days"):
			var cooldown: Variant = rule["cooldown_days"]
			if not (cooldown is int or cooldown is float) or int(cooldown) < 0:
				errors.append("%s: rules.%s.cooldown_days: must be an int >= 0" % [file, rule_id])
		if rule.has("once") and not (rule["once"] is bool):
			errors.append("%s: rules.%s.once: must be a bool" % [file, rule_id])
		if not (rule.get("effects") is Array):
			errors.append("%s: rules.%s.effects: missing required field (array)" % [file, rule_id])
		else:
			_validate_effects_array(file, "rules.%s.effects" % rule_id, rule["effects"], index, text_keys, errors)
		_validate_check_fail_forward(file, "rules.%s.when" % rule_id, rule.get("when"), errors)

## Checks data/rules/vacancies.json (data_templates.md section 13):
## roles.<role>.when_vacant_for_days a positive int, fill_from a non-empty
## array resolving against type "npcs", and select_by's `check`s carry
## fail_forward.
static func _validate_vacancies_rules(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
	var rules_bucket: Dictionary = index.get("rules", {})
	if not rules_bucket.has("vacancies"):
		return
	var data: Dictionary = rules_bucket["vacancies"]
	var file: String = String(sources.get("rules/vacancies", "?"))
	var roles: Variant = data.get("roles")
	if not (roles is Dictionary) or (roles as Dictionary).is_empty():
		errors.append("%s: roles: missing or empty required field" % file)
		return
	for role_id_variant in (roles as Dictionary).keys():
		var role_id: String = String(role_id_variant)
		var role: Dictionary = (roles as Dictionary)[role_id_variant]
		var days: Variant = role.get("when_vacant_for_days")
		if not (days is int or days is float) or int(days) <= 0:
			errors.append("%s: roles.%s.when_vacant_for_days: must be a positive int" % [file, role_id])
		var fill_from: Variant = role.get("fill_from")
		if not (fill_from is Array) or (fill_from as Array).is_empty():
			errors.append("%s: roles.%s.fill_from: missing or empty required field" % [file, role_id])
		else:
			for npc_variant in (fill_from as Array):
				_check_ref(file, "roles.%s.fill_from" % role_id, index, "npcs", String(npc_variant), errors)
		_validate_check_fail_forward(file, "roles.%s.select_by" % role_id, role.get("select_by"), errors)

## Checks an NPC's `traits` field (data_templates.md section 3): each key must
## be a known trait id (from data/rules/traits.json) and each value must fall
## within `trait_limits` (default min 0.0, max 1.0).
static func _validate_npc_traits(file: String, data: Dictionary, index: Dictionary, errors: PackedStringArray) -> void:
	var traits_field: Variant = data.get("traits")
	if not (traits_field is Dictionary):
		return
	var known_trait_ids: Array = _known_trait_ids(index)
	var limits: Dictionary = data.get("trait_limits", {})
	var min_value: float = float(limits.get("min", 0.0))
	var max_value: float = float(limits.get("max", 1.0))
	for trait_id_variant in (traits_field as Dictionary).keys():
		var trait_id: String = String(trait_id_variant)
		if not known_trait_ids.has(trait_id):
			errors.append("%s: traits: unknown trait '%s'" % [file, trait_id])
		var value: Variant = (traits_field as Dictionary)[trait_id_variant]
		if not (value is float or value is int) or float(value) < min_value or float(value) > max_value:
			errors.append("%s: traits.%s: value must be in %.1f..%.1f" % [file, trait_id, min_value, max_value])

## Checks one schedule-block array (schedules[day_type] or an override's
## blocks/add_blocks): each entry needs from/to (HH:MM, "to" may be "24:00"),
## a location that resolves against type "locations", and a snake_case activity.
static func _validate_blocks(file: String, field_prefix: String, blocks_variant: Variant, index: Dictionary, errors: PackedStringArray) -> void:
	if not (blocks_variant is Array):
		errors.append("%s: %s: must be an array" % [file, field_prefix])
		return
	for block_variant in (blocks_variant as Array):
		if not (block_variant is Dictionary):
			errors.append("%s: %s: each block must be an object" % [file, field_prefix])
			continue
		var block: Dictionary = block_variant
		_require(file, block, "from", "String", errors)
		_require(file, block, "to", "String", errors)
		_require(file, block, "location", "String", errors)
		_require(file, block, "activity", "String", errors)
		if block.get("from") is String and not _is_hhmm(String(block["from"])):
			errors.append("%s: %s.from: '%s' is not HH:MM" % [file, field_prefix, block["from"]])
		if block.get("to") is String and not _is_hhmm(String(block["to"]), true):
			errors.append("%s: %s.to: '%s' is not HH:MM (or 24:00)" % [file, field_prefix, block["to"]])
		if block.get("location") is String:
			_check_ref(file, "%s.location" % field_prefix, index, "locations", String(block["location"]), errors)
		if block.get("activity") is String and not _is_snake_case(String(block["activity"])):
			errors.append("%s: %s.activity: '%s' is not snake_case" % [file, field_prefix, block["activity"]])

## Checks one NPC's schedule_overrides array: id unique within the array, int
## priority, exactly one of add_blocks / (replace_day_type + blocks), and
## add_blocks entries each have a day_type field.
static func _validate_overrides(file: String, overrides: Array, index: Dictionary, errors: PackedStringArray) -> void:
	var seen_ids: Dictionary = {}
	for override_variant in overrides:
		if not (override_variant is Dictionary):
			errors.append("%s: schedule_overrides: each entry must be an object" % file)
			continue
		var override: Dictionary = override_variant
		_require(file, override, "id", "String", errors)
		var override_id: String = String(override.get("id", ""))
		if seen_ids.has(override_id):
			errors.append("%s: schedule_overrides: duplicate override id '%s'" % [file, override_id])
		else:
			seen_ids[override_id] = true
		var priority: Variant = override.get("priority")
		if not (priority is int) and not (priority is float):
			errors.append("%s: schedule_overrides.%s.priority: missing or not an int" % [file, override_id])
		var has_add: bool = override.has("add_blocks")
		var has_replace: bool = override.has("replace_day_type") and override.has("blocks")
		if has_add == has_replace:
			errors.append("%s: schedule_overrides.%s: must have exactly one of add_blocks or (replace_day_type + blocks)" % [file, override_id])
		if has_add:
			for add_block_variant in (override.get("add_blocks", []) as Array):
				if add_block_variant is Dictionary and not (add_block_variant as Dictionary).has("day_type"):
					errors.append("%s: schedule_overrides.%s.add_blocks: missing required field 'day_type'" % [file, override_id])
			_validate_blocks(file, "schedule_overrides.%s.add_blocks" % override_id, override.get("add_blocks", []), index, errors)
		if has_replace:
			if not DAY_TYPES.has(String(override.get("replace_day_type", ""))):
				errors.append("%s: schedule_overrides.%s.replace_day_type: not a known day type" % [file, override_id])
			_validate_blocks(file, "schedule_overrides.%s.blocks" % override_id, override.get("blocks", []), index, errors)

## Checks every entry under type "dialogue" (data_templates.md section 7): id
## matches the filename and is snake_case, speaker resolves against type
## "npcs", start resolves in nodes, and every node (plain or variants[]).
static func _validate_dialogue(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var dialogues: Dictionary = index.get("dialogue", {})
	for dialogue_id in dialogues.keys():
		var data: Dictionary = dialogues[dialogue_id]
		var file: String = String(sources.get("dialogue/%s" % dialogue_id, "?"))
		var expected_id: String = file.get_file().get_basename()
		if file != "?" and String(dialogue_id) != expected_id:
			errors.append("%s: id: '%s' does not match filename '%s'" % [file, dialogue_id, expected_id])
		if not _is_snake_case(String(dialogue_id)):
			errors.append("%s: id: '%s' is not snake_case" % [file, dialogue_id])
		_require(file, data, "speaker", "String", errors)
		_require(file, data, "start", "String", errors)
		if data.get("speaker") is String:
			_check_ref(file, "speaker", index, "npcs", String(data["speaker"]), errors)
		var nodes: Variant = data.get("nodes")
		if not (nodes is Dictionary) or (nodes as Dictionary).is_empty():
			errors.append("%s: nodes: missing or empty required field" % file)
			continue
		var nodes_dict: Dictionary = nodes
		if data.get("start") is String and not nodes_dict.has(String(data["start"])):
			errors.append("%s: start: '%s' not found in nodes" % [file, data["start"]])
		for node_id in nodes_dict.keys():
			_validate_dialogue_node(file, String(node_id), nodes_dict[node_id], nodes_dict, index, text_keys, errors)

## Checks one dialogue node: a `variants[]` node validates each variant as a
## branch (no choices allowed there); a plain node validates itself as a branch.
static func _validate_dialogue_node(file: String, node_id: String, node: Variant, nodes: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	if not (node is Dictionary):
		errors.append("%s: nodes.%s: must be an object" % [file, node_id])
		return
	var node_dict: Dictionary = node
	if node_dict.has("variants"):
		var variants: Variant = node_dict["variants"]
		if not (variants is Array) or (variants as Array).is_empty():
			errors.append("%s: nodes.%s.variants: must be a non-empty array" % [file, node_id])
			return
		for i in range((variants as Array).size()):
			var variant: Variant = (variants as Array)[i]
			if variant is Dictionary and (variant as Dictionary).has("when"):
				_validate_condition_trait_refs(file, "nodes.%s.variants[%d].when" % [node_id, i], (variant as Dictionary)["when"], index, errors)
			_validate_dialogue_branch(file, "nodes.%s.variants[%d]" % [node_id, i], variant, nodes, index, text_keys, errors, true)
	else:
		_validate_dialogue_branch(file, "nodes.%s" % node_id, node_dict, nodes, index, text_keys, errors, false)

## Checks one node/variant branch: required text_key (must resolve in
## text_keys), and either a non-empty choices[] (node-only; each validated by
## _validate_dialogue_choice) or exactly one of next (must resolve in nodes)/end.
static func _validate_dialogue_branch(file: String, field_prefix: String, branch: Variant, nodes: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray, is_variant: bool) -> void:
	if not (branch is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var branch_dict: Dictionary = branch
	var text_key: String = String(branch_dict.get("text_key", ""))
	if text_key.is_empty():
		errors.append("%s: %s.text_key: missing required field" % [file, field_prefix])
	else:
		_check_text_key(file, "%s.text_key" % field_prefix, text_key, text_keys, errors)
	if branch_dict.has("speaker"):
		var speaker_override: Variant = branch_dict["speaker"]
		if not (speaker_override is String):
			errors.append("%s: %s.speaker: must be a String" % [file, field_prefix])
		elif String(speaker_override) != "narrator":
			_check_ref(file, "%s.speaker" % field_prefix, index, "npcs", String(speaker_override), errors)
	var choices_variant: Variant = branch_dict.get("choices", [])
	var has_choices: bool = choices_variant is Array and not (choices_variant as Array).is_empty()
	if not is_variant and has_choices:
		for i in range((choices_variant as Array).size()):
			_validate_dialogue_choice(file, "%s.choices[%d]" % [field_prefix, i], (choices_variant as Array)[i], nodes, index, text_keys, errors)
		return
	var has_next: bool = branch_dict.has("next")
	var has_end: bool = bool(branch_dict.get("end", false))
	if has_next == has_end:
		errors.append("%s: %s: must have exactly one of next or end" % [file, field_prefix])
	elif has_next and not nodes.has(String(branch_dict["next"])):
		errors.append("%s: %s.next: '%s' not found in nodes" % [file, field_prefix, branch_dict["next"]])

## Checks one choice: required text_key (must resolve), exactly one of next
## (must resolve in nodes)/end, and every effects[] key is known or stubbed
## (an `add_debt` effect's payload is further checked by _validate_add_debt_payload).
static func _validate_dialogue_choice(file: String, field_prefix: String, choice: Variant, nodes: Dictionary, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	if not (choice is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var choice_dict: Dictionary = choice
	var text_key: String = String(choice_dict.get("text_key", ""))
	if text_key.is_empty():
		errors.append("%s: %s.text_key: missing required field" % [file, field_prefix])
	else:
		_check_text_key(file, "%s.text_key" % field_prefix, text_key, text_keys, errors)
	var has_next: bool = choice_dict.has("next")
	var has_end: bool = bool(choice_dict.get("end", false))
	if has_next == has_end:
		errors.append("%s: %s: must have exactly one of next or end" % [file, field_prefix])
	elif has_next and not nodes.has(String(choice_dict["next"])):
		errors.append("%s: %s.next: '%s' not found in nodes" % [file, field_prefix, choice_dict["next"]])
	for effect_variant in choice_dict.get("effects", []):
		if not (effect_variant is Dictionary) or (effect_variant as Dictionary).is_empty():
			continue
		var effect: Dictionary = effect_variant
		var key: String = String(effect.keys()[0])
		if not KNOWN_EFFECT_KEYS.has(key) and not STUBBED_EFFECT_KEYS.has(key):
			errors.append("%s: %s.effects: unknown effect key '%s'" % [file, field_prefix, key])
		if key == "add_debt":
			_validate_add_debt_payload(file, "%s.effects.add_debt" % field_prefix, effect["add_debt"], index, text_keys, errors)
		if key == "trait_delta":
			_validate_trait_delta_payload(file, "%s.effects.trait_delta" % field_prefix, effect["trait_delta"], index, errors)
		if key == "add_memory":
			_validate_add_memory_payload(file, "%s.effects.add_memory" % field_prefix, effect["add_memory"], index, errors)
		if key == "set_npc_state":
			_validate_set_npc_state_payload(file, "%s.effects.set_npc_state" % field_prefix, effect["set_npc_state"], index, errors)
		if key == "move_npc_home":
			_validate_move_npc_home_payload(file, "%s.effects.move_npc_home" % field_prefix, effect["move_npc_home"], index, errors)
		if key == "spawn_npc":
			_check_ref(file, "%s.effects.spawn_npc" % field_prefix, index, "npcs", String(effect["spawn_npc"]), errors)

## Checks every entry under type "barks" (data_templates.md section 7): npc
## resolves against type "npcs", each barks[] entry has a positive int
## cooldown_min and non-empty lines[] whose keys all resolve in text_keys.
static func _validate_barks(index: Dictionary, sources: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	var barks_bucket: Dictionary = index.get("barks", {})
	for npc_id in barks_bucket.keys():
		var data: Dictionary = barks_bucket[npc_id]
		var file: String = String(sources.get("barks/%s" % npc_id, "?"))
		_require(file, data, "npc", "String", errors)
		if data.get("npc") is String:
			_check_ref(file, "npc", index, "npcs", String(data["npc"]), errors)
		var barks: Variant = data.get("barks")
		if not (barks is Array) or (barks as Array).is_empty():
			errors.append("%s: barks: missing or empty required field" % file)
			continue
		for i in range((barks as Array).size()):
			var entry_variant: Variant = (barks as Array)[i]
			if not (entry_variant is Dictionary):
				errors.append("%s: barks[%d]: must be an object" % [file, i])
				continue
			var entry: Dictionary = entry_variant
			var cooldown: Variant = entry.get("cooldown_min")
			if not ((cooldown is int or cooldown is float) and int(cooldown) > 0):
				errors.append("%s: barks[%d].cooldown_min: must be a positive int" % [file, i])
			var lines: Variant = entry.get("lines")
			if not (lines is Array) or (lines as Array).is_empty():
				errors.append("%s: barks[%d].lines: missing or empty required field" % [file, i])
			else:
				for j in range((lines as Array).size()):
					_check_text_key(file, "barks[%d].lines[%d]" % [i, j], String((lines as Array)[j]), text_keys, errors)

## Checks an `add_debt` effect payload (data_templates.md section 1/2): direction
## must be one of DEBT_DIRECTIONS, npc must resolve against type "npcs", size
## must be one of DEBT_SIZES, and note_key (if present) must resolve in text_keys.
static func _validate_add_debt_payload(file: String, field_prefix: String, payload: Variant, index: Dictionary, text_keys: Dictionary, errors: PackedStringArray) -> void:
	if not (payload is Dictionary):
		errors.append("%s: %s: must be an object" % [file, field_prefix])
		return
	var payload_dict: Dictionary = payload
	var direction: String = String(payload_dict.get("direction", ""))
	if not DEBT_DIRECTIONS.has(direction):
		errors.append("%s: %s.direction: '%s' is not one of %s" % [file, field_prefix, direction, DEBT_DIRECTIONS])
	var npc: String = String(payload_dict.get("npc", ""))
	if npc.is_empty():
		errors.append("%s: %s.npc: missing required field" % [file, field_prefix])
	else:
		_check_ref(file, "%s.npc" % field_prefix, index, "npcs", npc, errors)
	var size: String = String(payload_dict.get("size", ""))
	if not DEBT_SIZES.has(size):
		errors.append("%s: %s.size: '%s' is not one of %s" % [file, field_prefix, size, DEBT_SIZES])
	if payload_dict.has("note_key"):
		_check_text_key(file, "%s.note_key" % field_prefix, String(payload_dict["note_key"]), text_keys, errors)

## Checks data/rules/debt_sizes.json (file stem "debt_sizes"): each of
## small/medium/large must be present and a positive int.
static func _validate_debt_sizes(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
	var rules: Dictionary = index.get("rules", {})
	if not rules.has("debt_sizes"):
		return
	var data: Dictionary = rules["debt_sizes"]
	var file: String = String(sources.get("rules/debt_sizes", "?"))
	for size in DEBT_SIZES:
		var value: Variant = data.get(size)
		if not (value is int or value is float) or int(value) <= 0:
			errors.append("%s: '%s': must be a positive int" % [file, size])

## Returns whether value is a valid "HH:MM" minute-of-day (00-23 hours, 00-59
## minutes), or "24:00" exactly when allow_24 is true.
static func _is_hhmm(value: String, allow_24: bool = false) -> bool:
	if allow_24 and value == "24:00":
		return true
	var parts: PackedStringArray = value.split(":")
	if parts.size() != 2 or parts[0].length() != 2 or parts[1].length() != 2:
		return false
	if not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	var hour: int = int(parts[0])
	var minute: int = int(parts[1])
	return hour >= 0 and hour <= 23 and minute >= 0 and minute <= 59

## Checks a location's anchors array: non-empty, each entry a unique
## snake_case string.
static func _validate_anchors(file: String, anchors: Array, errors: PackedStringArray) -> void:
	if anchors.is_empty():
		errors.append("%s: anchors: must be a non-empty list" % file)
		return
	var seen_anchors: Dictionary = {}
	for anchor_variant in anchors:
		var anchor: String = String(anchor_variant)
		if not (anchor_variant is String) or not _is_snake_case(anchor):
			errors.append("%s: anchors: '%s' is not a snake_case string" % [file, anchor])
		elif seen_anchors.has(anchor):
			errors.append("%s: anchors: duplicate anchor '%s'" % [file, anchor])
		else:
			seen_anchors[anchor] = true

## Returns whether value matches ^[a-z][a-z0-9_]*$ (lowercase, digits, underscores,
## starting with a lowercase letter).
static func _is_snake_case(value: String) -> bool:
	if value.is_empty():
		return false
	var first: String = value[0]
	if first < "a" or first > "z":
		return false
	for i in range(1, value.length()):
		var c: String = value[i]
		var is_lower: bool = c >= "a" and c <= "z"
		var is_digit: bool = c >= "0" and c <= "9"
		if not is_lower and not is_digit and c != "_":
			return false
	return true

## Appends an error if dict[field] is missing or does not match type_name
## ("String"/"bool"/"int"/"Array"; "int" also accepts float, since JSON
## numbers decode as float).
static func _require(file: String, dict: Dictionary, field: String, type_name: String, errors: PackedStringArray) -> void:
	if not dict.has(field):
		errors.append("%s: %s: missing required field" % [file, field])
		return
	var value: Variant = dict[field]
	var ok: bool = true
	match type_name:
		"String":
			ok = value is String and not (value as String).is_empty()
		"bool":
			ok = value is bool
		"int":
			ok = value is int or value is float
		"Array":
			ok = value is Array
	if not ok:
		errors.append("%s: %s: expected %s" % [file, field, type_name])

## Appends an error if a referenced id does not exist under ref_type in index.
static func _check_ref(file: String, field: String, index: Dictionary, ref_type: String, ref_id: String, errors: PackedStringArray) -> void:
	var bucket: Dictionary = index.get(ref_type, {})
	if not bucket.has(ref_id):
		errors.append("%s: %s: dangling reference '%s' not found in %s" % [file, field, ref_id, ref_type])

## Appends an error if a localization key is set but missing from text_keys.
static func _check_text_key(file: String, field: String, key: String, text_keys: Dictionary, errors: PackedStringArray) -> void:
	if key.is_empty():
		return
	if not text_keys.has(key):
		errors.append("%s: %s: dangling reference '%s' not found in text keys" % [file, field, key])
