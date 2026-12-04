class_name QuestFormat
extends RefCounted
## Pure, static Kuwaderno Quests-tab formatting. No autoload access —
## KuwadernoPanel (scripts/ui/kuwaderno.gd) holds state and calls into this,
## same pattern as KuwadernoFormat/TraitRules.

## Builds one display row string for a quest node: "kuwaderno.quest.row"
## (%s title, %s state label, %s current-objective label, %s days left on any
## active timer, or "kuwaderno.quest.no_timer" if it has none/isn't running).
static func quest_row_text(node_data: Dictionary, state: String, quest_progress: Dictionary, quest_timers: Array, today: int, texts: Dictionary) -> String:
	var title: String = String(texts.get(String(node_data.get("title_key", "")), String(node_data.get("title_key", ""))))
	var state_label: String = String(texts.get("kuwaderno.quest.state.%s" % state, state))
	var objective_text: String = objective_label(node_data, quest_progress, texts)
	var days_left: String = days_left_text(node_data, quest_timers, today, texts)
	var template: String = String(texts.get("kuwaderno.quest.row", "kuwaderno.quest.row"))
	return template % [title, state_label, objective_text, days_left]

## Returns the label for node_data's current objective (per quest_progress's
## objective_index), or "kuwaderno.quest.no_objective" once index is out of range.
static func objective_label(node_data: Dictionary, quest_progress: Dictionary, texts: Dictionary) -> String:
	var objectives: Array = node_data.get("objectives", [])
	var node_id: String = String(node_data.get("id", ""))
	var index: int = int((quest_progress.get(node_id, {}) as Dictionary).get("objective_index", 0))
	if index < 0 or index >= objectives.size():
		return String(texts.get("kuwaderno.quest.no_objective", "kuwaderno.quest.no_objective"))
	var obj: Dictionary = objectives[index]
	var label_key: String = String(obj.get("label_key", ""))
	return String(texts.get(label_key, label_key))

## Returns the days remaining (as a string) on node_data's running timer, if
## any entry in quest_timers belongs to it and matches one of its declared
## timers; "kuwaderno.quest.no_timer" otherwise.
static func days_left_text(node_data: Dictionary, quest_timers: Array, today: int, texts: Dictionary) -> String:
	var node_id: String = String(node_data.get("id", ""))
	var timer_defs: Array = node_data.get("timers", [])
	for timer_entry_variant in quest_timers:
		var timer_entry: Dictionary = timer_entry_variant
		if String(timer_entry.get("quest_id", "")) != node_id:
			continue
		var timer_id: String = String(timer_entry.get("timer_id", ""))
		for timer_def_variant in timer_defs:
			var timer_def: Dictionary = timer_def_variant
			if String(timer_def.get("id", "")) != timer_id:
				continue
			var start_day: int = int(timer_entry.get("start_day", today))
			var days_left: int = int(timer_def.get("days", 0)) - (today - start_day)
			return str(maxi(days_left, 0))
	return String(texts.get("kuwaderno.quest.no_timer", "kuwaderno.quest.no_timer"))
