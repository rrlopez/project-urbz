class_name DataValidator
extends RefCounted
## Pure, no-autoload validator for the data loaded by DataRegistry (data
## templates sections 9/10/11; objects per Step 3). Checks required fields,
## dangling references (items/locations/needs/text keys) and reports
## duplicate IDs recorded during indexing. Errors are plain strings shaped
## "res://data/<file>: <field>: <message>".

## Validates the full index against sources (type/id -> file path) and
## text_keys (known localization keys). Returns all error strings found.
static func validate(index: Dictionary, sources: Dictionary, text_keys: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	_validate_items(index, sources, text_keys, errors)
	_validate_locations(index, sources, text_keys, errors)
	_validate_objects(index, sources, text_keys, errors)
	_validate_needs(index, sources, errors)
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
