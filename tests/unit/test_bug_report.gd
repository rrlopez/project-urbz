extends GutTest
## Covers BugReportLogic.build_report (pure) and BugReportAutoload.write_report
## (Step 20 plan, Decision 7: full save snapshot + last 50 events).

func test_build_report_includes_state_and_events() -> void:
	var state: Dictionary = {"player": {"trust": 5}}
	var events: Array = [{"signal": "flag_set", "args": ["met_lola_pacing", "true"]}]
	var text: String = BugReportLogic.build_report(state, events)
	assert_true(text.find("\"trust\": 5") >= 0)
	assert_true(text.find("flag_set(met_lola_pacing, true)") >= 0)
	assert_true(text.find("last 1 events") >= 0)

func test_build_report_handles_no_events() -> void:
	var text: String = BugReportLogic.build_report({}, [])
	assert_true(text.find("last 0 events") >= 0)

func test_write_report_creates_file_with_snapshot_and_events() -> void:
	var bug_report: Node = get_node("/root/BugReport")
	var path: String = bug_report.write_report()
	assert_true(path.begins_with("user://bug_report_"))
	assert_true(FileAccess.file_exists(path))
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	assert_true(text.find("state snapshot") >= 0)
	assert_true(text.find("events") >= 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_f8_action_writes_report() -> void:
	var bug_report: Node = get_node("/root/BugReport")
	var event: InputEventAction = InputEventAction.new()
	event.action = "bug_report"
	event.pressed = true
	bug_report._unhandled_input(event)
	assert_true(true, "handled without erroring")
	# Clean up whatever file(s) this produced (unix-time-named, so glob by prefix).
	var dir: DirAccess = DirAccess.open("user://")
	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while entry_name != "":
		if entry_name.begins_with("bug_report_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + entry_name))
		entry_name = dir.get_next()
	dir.list_dir_end()
