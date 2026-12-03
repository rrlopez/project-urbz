class_name ObjectLoader
extends RefCounted
## Minimal, static loader/parser for data/objects/<id>.json interactable-object
## definitions (data_templates.md section 11). Replaced by the real DataRegistry
## in Step 7 (see docs/wiki/plans/step-3.md D1); this only loads /data/objects.

const OBJECTS_DIR: String = "res://data/objects/"
const TEXT_EN_PATH: String = "res://data/text/en.json"

static var _text_cache: Dictionary = {}

## Reads and parses data/objects/<object_id>.json, validates it, and returns
## {"ok": bool, "data": Dictionary, "errors": Array[String]}.
static func load_object(object_id: String) -> Dictionary:
	var path: String = OBJECTS_DIR + object_id + ".json"
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "errors": ["%s: file not found" % path]}
	var text: String = FileAccess.get_file_as_string(path)
	return parse(text, path)

## Pure JSON parse + validate; path is only used to label error messages.
static func parse(json_text: String, path: String = "<string>") -> Dictionary:
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return {"ok": false, "data": {}, "errors": ["%s: parse error or not a JSON object" % path]}
	var data: Dictionary = parsed
	var errors: Array = validate(data, path)
	return {"ok": errors.is_empty(), "data": data, "errors": errors}

## Pure validation of a parsed object definition against the required schema:
## id, name_key, actions[].id/label_key/duration_min. Returns a list of error
## strings (empty if valid).
static func validate(data: Dictionary, path: String = "<string>") -> Array:
	var errors: Array = []
	if not data.has("id") or String(data.get("id", "")).is_empty():
		errors.append("%s: missing required field 'id'" % path)
	if not data.has("name_key") or String(data.get("name_key", "")).is_empty():
		errors.append("%s: missing required field 'name_key'" % path)
	var actions: Variant = data.get("actions")
	if not (actions is Array) or (actions as Array).is_empty():
		errors.append("%s: missing or empty required field 'actions'" % path)
		return errors
	for i in range(actions.size()):
		var action: Variant = actions[i]
		if not (action is Dictionary):
			errors.append("%s: actions[%d] must be an object" % [path, i])
			continue
		var action_dict: Dictionary = action
		if not action_dict.has("id") or String(action_dict.get("id", "")).is_empty():
			errors.append("%s: actions[%d] missing required field 'id'" % [path, i])
		if not action_dict.has("label_key") or String(action_dict.get("label_key", "")).is_empty():
			errors.append("%s: actions[%d] missing required field 'label_key'" % [path, i])
		if not action_dict.has("duration_min"):
			errors.append("%s: actions[%d] missing required field 'duration_min'" % [path, i])
	return errors

## Returns the implicit default action (actions[0]) for a validated object
## definition, or an empty Dictionary when it has no actions.
static func get_default_action(data: Dictionary) -> Dictionary:
	var actions: Variant = data.get("actions")
	if not (actions is Array) or (actions as Array).is_empty():
		return {}
	return actions[0]

## Looks up a localized string by key from data/text/en.json, caching the file
## contents after the first read. Returns the key itself if not found (visible
## fallback rather than a blank string).
static func get_text(key: String) -> String:
	if _text_cache.is_empty():
		if FileAccess.file_exists(TEXT_EN_PATH):
			var text: String = FileAccess.get_file_as_string(TEXT_EN_PATH)
			var parsed: Variant = JSON.parse_string(text)
			if parsed is Dictionary:
				_text_cache = parsed
	return String(_text_cache.get(key, key))
