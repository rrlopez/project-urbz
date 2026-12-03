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

## Validates the full index against sources (type/id -> file path) and
## text_keys (known localization keys). Returns all error strings found.
static func validate(index: Dictionary, sources: Dictionary, text_keys: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	_validate_items(index, sources, text_keys, errors)
	_validate_locations(index, sources, text_keys, errors)
	_validate_objects(index, sources, text_keys, errors)
	_validate_needs(index, sources, errors)
	_validate_npcs(index, sources, errors)
	return errors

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
