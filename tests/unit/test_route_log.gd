extends GutTest
## Covers RouteLogLogic (pure) and the RouteLogAutoload's file append (Step 20 plan).

func test_entry_for_shape() -> void:
	var entry: Dictionary = RouteLogLogic.entry_for(
		"clearance_shortcut_matibag", "active", {"route_type": "shortcut"}, "web_act1_clearance", 3, "09:15"
	)
	assert_eq(entry, {
		"day": 3, "time": "09:15", "web": "web_act1_clearance",
		"node": "clearance_shortcut_matibag", "route_type": "shortcut", "state": "active",
	})

func test_autoload_appends_line_on_quest_node_active() -> void:
	var path: String = "user://route_log.jsonl"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_node("/root/GameState").set_quest_state("clearance_shortcut_matibag", "active")
	assert_true(FileAccess.file_exists(path))
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	assert_true(text.find("clearance_shortcut_matibag") >= 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_autoload_ignores_non_quest_node_state_changes() -> void:
	var path: String = "user://route_log.jsonl"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_node("/root/GameState").set_quest_state("web_act1_clearance", "active")
	assert_false(FileAccess.file_exists(path))
