class_name BugReportLogic
extends RefCounted
## Pure text-building helper for BugReport (scripts/debug/bug_report.gd): no
## autoload/scene-tree access, safe to unit test directly.

## Builds the full F8 bug-report text: a JSON-pretty-printed full save-shape
## snapshot (Step 20 Decision 7: "full save-equivalent snapshot ... for
## maximum debugging value") followed by the last 50 EventLog entries, one
## per line as "<signal>(<args, comma-joined>)".
static func build_report(state: Dictionary, events: Array) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("UGNAYAN bug report")
	lines.append("generated_at: %s" % Time.get_datetime_string_from_system())
	lines.append("")
	lines.append("--- state snapshot ---")
	lines.append(JSON.stringify(state, "\t"))
	lines.append("")
	lines.append("--- last %d events ---" % events.size())
	for entry_variant in events:
		var entry: Dictionary = entry_variant
		var args: Array = entry.get("args", [])
		lines.append("%s(%s)" % [String(entry.get("signal", "")), ", ".join(args)])
	return "\n".join(lines)
