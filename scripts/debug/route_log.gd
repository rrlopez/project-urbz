class_name RouteLogAutoload
extends Node
## Autoload (registered after EventLog in project.godot [autoload]). Appends
## one JSON line to user://route_log.jsonl (no rotation/size cap, Step 20
## Decision "both start and completion") every time a quest_node's state
## becomes "active" (route start) or "done" (route completion). Local file
## only, no network (plan: "local route-choice log").

const LOG_PATH: String = "user://route_log.jsonl"

func _ready() -> void:
	get_node("/root/EventBus").quest_state_changed.connect(_on_quest_state_changed)

func _on_quest_state_changed(quest_id: String, state: String) -> void:
	if state != "active" and state != "done":
		return
	var registry: Node = get_node("/root/DataRegistry")
	var node_data: Dictionary = registry.get_entry("quests", quest_id)
	if String(node_data.get("type", "")) != "quest_node":
		return
	var web_id: String = _find_web_id(registry, quest_id)
	var clock: Node = get_node("/root/GameClock")
	var entry: Dictionary = RouteLogLogic.entry_for(
		quest_id, state, node_data, web_id,
		clock.get_day_index(), ClockMath.format_hhmm(clock.get_minute_of_day())
	)
	_append_line(JSON.stringify(entry))

## Returns the id of the web whose `nodes[]` contains node_id, or "" if none.
func _find_web_id(registry: Node, node_id: String) -> String:
	for id_variant in registry.get_ids("quests"):
		var id: String = String(id_variant)
		var data: Dictionary = registry.get_entry("quests", id)
		if String(data.get("type", "")) != "web":
			continue
		if (data.get("nodes", []) as Array).has(node_id):
			return id
	return ""

## Appends one line to LOG_PATH, creating it first if it doesn't exist yet
## (FileAccess has no dedicated append mode; READ_WRITE + seek_end() on an
## existing file appends correctly, docs/reference/godot-api-notes.md 2026-12-04).
func _append_line(line: String) -> void:
	if not FileAccess.file_exists(LOG_PATH):
		var created: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
		if created != null:
			created.close()
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if file == null:
		push_warning("[RouteLog] _append_line: could not open '%s'" % LOG_PATH)
		return
	file.seek_end()
	file.store_line(line)
	file.close()
