class_name BugReportAutoload
extends Node
## Autoload (registered after EventLog/RouteLog in project.godot [autoload]).
## On the `bug_report` InputMap action (F8), writes a full save-equivalent
## snapshot (SaveManager.snapshot()) plus the last 50 EventLog entries to
## user://bug_report_<unix_time>.txt (Step 20 Decision 7). Dev-and-playtest
## tool: never blocks input, works in exported builds too so a tester can use it.

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("bug_report"):
		write_report()

## Builds and writes one bug report file; returns the user:// path written to.
func write_report() -> String:
	var state: Dictionary = get_node("/root/SaveManager").snapshot()
	var events: Array = get_node("/root/EventLog").get_entries()
	var text: String = BugReportLogic.build_report(state, events)
	var path: String = "user://bug_report_%d.txt" % int(Time.get_unix_time_from_system())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("[BugReport] write_report: could not open '%s' for writing" % path)
		return ""
	file.store_string(text)
	file.close()
	print("[BugReport] wrote %s" % path)
	return path
