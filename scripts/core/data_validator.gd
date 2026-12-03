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
	"add_debt", "set_promise", "trait_delta", "add_memory",
]
## Effect keys stubbed in EffectRunnerAutoload.STUBBED_KEYS (duplicated here: this validator
## has no autoload access).
const STUBBED_EFFECT_KEYS: PackedStringArray = [
	"relationship_delta", "start_quest", "set_quest_state",
	"set_npc_state", "move_npc_home", "spawn_npc", "add_schedule_override", "start_rumor",
	"play_event", "unlock_district", "unlock_service", "add_skill_xp", "add_stat",
	"set_skill_level", "add_growth_points", "add_perk", "start_job", "promote_job",
	"quit_job", "fire_from_job", "add_job_performance", "add_title", "add_pesos",
]
## Valid `add_debt` direction values (data_templates.md section 1/2).
const DEBT_DIRECTIONS: PackedStringArray = ["owed_to_player", "owed_by_player"]
## Valid `add_debt` size values (data_templates.md section 2, data/rules/debt_sizes.json keys).
const DEBT_SIZES: PackedStringArray = ["small", "medium", "large"]

## Validates the full index against sources (type/id -> file path) and
## text_keys (known localization keys). Returns all error strings found.
static func validate(index: Dictionary, sources: Dictionary, text_keys: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	_validate_items(index, sources, text_keys, errors)
	_validate_locations(index, sources, text_keys, errors)
	_validate_objects(index, sources, text_keys, errors)
	_validate_needs(index, sources, errors)
	_validate_npcs(index, sources, errors)
	_validate_dialogue(index, sources, text_keys, errors)
	_validate_barks(index, sources, text_keys, errors)
	_validate_debt_sizes(index, sources, errors)
	_validate_traits_rules(index, sources, errors)
	return errors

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
## "locations"), schedules keyed by a known day type with valid blocks, and
## schedule_overrides (id unique per NPC, int priority, exactly one of
## add_blocks / (replace_day_type + blocks), add_blocks entries need day_type).
static func _validate_npcs(index: Dictionary, sources: Dictionary, errors: PackedStringArray) -> void:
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
