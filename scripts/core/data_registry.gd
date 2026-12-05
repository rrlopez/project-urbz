extends Node
## Autoload (first autoload, before EventBus; depends on nothing). Recursively
## loads every res://data/**/*.json file into `{type: {id: Dictionary}}`,
## where type is the first folder under the data root (items/locations/
## objects/rules/text/...). Files with no top-level "id" are keyed by file
## stem; district location files and the needs rules file additionally index
## each of their sub-entries' ids under their own type ("locations"/"needs").
## In debug builds, runs DataValidator after loading and logs any errors via
## push_error (never blocks startup; data_templates.md section 9/10/11).

## Emitted once load_all() finishes, with the total parse+validation error count.
signal data_loaded(error_count: int)

var _index: Dictionary = {}
var _sources: Dictionary = {}
var _errors: PackedStringArray = PackedStringArray()

func _ready() -> void:
	load_all()

## Scans root recursively, parses every .json file into the index, validates
## in debug builds, and emits data_loaded. Safe to call again to reload.
func load_all(root: String = "res://data") -> void:
	_index = {}
	_sources = {}
	_errors = PackedStringArray()
	_scan_dir(root, root)
	if OS.is_debug_build():
		var text_keys: Dictionary = _index.get("text", {}).get("en", {})
		_errors.append_array(DataValidator.validate(_index, _sources, text_keys))
	for error in _errors:
		push_error("[DataRegistry] %s" % error)
	print("DATA_REGISTRY: %d error(s)" % _errors.size())
	data_loaded.emit(_errors.size())

## Returns the parsed data for type/id, or an empty Dictionary if missing.
func get_entry(type: String, id: String) -> Dictionary:
	return _index.get(type, {}).get(id, {})

## Returns whether type/id was loaded.
func has_entry(type: String, id: String) -> bool:
	return _index.get(type, {}).has(id)

## Returns every id registered under type.
func get_ids(type: String) -> PackedStringArray:
	var bucket: Dictionary = _index.get(type, {})
	var ids: PackedStringArray = PackedStringArray()
	for id in bucket.keys():
		ids.append(String(id))
	return ids

## Returns every parse and validation error recorded by the last load_all().
func get_errors() -> PackedStringArray:
	return _errors

## Recursively walks dir_path, indexing every .json file found. data_root is
## passed through unchanged to compute each file's type (first folder under it).
func _scan_dir(dir_path: String, data_root: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while entry_name != "":
		var full_path: String = dir_path.path_join(entry_name)
		if dir.current_is_dir():
			_scan_dir(full_path, data_root)
		elif entry_name.ends_with(".json"):
			_process_file(full_path, data_root)
		entry_name = dir.get_next()
	dir.list_dir_end()

## Parses one .json file and indexes it, or records a parse error.
func _process_file(path: String, data_root: String) -> void:
	var type: String = _type_for_path(path, data_root)
	var text: String = FileAccess.get_file_as_string(path)
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		_errors.append("%s: line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return
	var parsed: Variant = json.get_data()
	if not (parsed is Dictionary):
		_errors.append("%s: root must be a JSON object" % path)
		return
	_index_entry(type, path, parsed)

## Returns the first folder name under data_root for a given file path, except
## dialogue/barks/*.json files, which index under type "barks" instead of
## "dialogue" so a bark file's filename-derived key (its npc id) can never
## collide with a dialogue id in the same bucket.
func _type_for_path(path: String, data_root: String) -> String:
	var prefix: String = data_root.trim_suffix("/") + "/"
	var relative: String = path.trim_prefix(prefix)
	if relative.begins_with("dialogue/barks/"):
		return "barks"
	if relative.begins_with("skills/perks/"):
		return "perks"
	var parts: PackedStringArray = relative.split("/")
	return parts[0] if parts.size() > 0 else ""

## Indexes a parsed file's top-level entry, plus sub-entries for district
## location files (each locations[].id) and the needs rules file (each
## needs[].id), so refs to individual locations/needs resolve.
func _index_entry(type: String, path: String, data: Dictionary) -> void:
	var key: String = String(data.get("id", ""))
	if key.is_empty():
		key = path.get_file().get_basename()
	_store(type, key, path, data)
	if type == "locations" and data.get("locations") is Array:
		for entry_variant in (data["locations"] as Array):
			if entry_variant is Dictionary and (entry_variant as Dictionary).has("id"):
				var entry: Dictionary = entry_variant
				_store("locations", String(entry["id"]), path, entry)
	if type == "rules" and key == "needs" and data.get("needs") is Array:
		for need_variant in (data["needs"] as Array):
			if need_variant is Dictionary and (need_variant as Dictionary).has("id"):
				var need_entry: Dictionary = need_variant
				_store("needs", String(need_entry["id"]), path, need_entry)

## Stores data under index[type][key], or records a duplicate-id error if
## that type/key was already indexed by a different file.
func _store(type: String, key: String, path: String, data: Dictionary) -> void:
	if not _index.has(type):
		_index[type] = {}
	var bucket: Dictionary = _index[type]
	var source_key: String = "%s/%s" % [type, key]
	if bucket.has(key):
		_errors.append("%s: id: duplicate id '%s' (also in %s)" % [path, key, String(_sources.get(source_key, "?"))])
		return
	bucket[key] = data
	_sources[source_key] = path
