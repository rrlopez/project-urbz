class_name LabScenarioLogic
## Pure static helpers for evaluating Mechanics Lab scenario assertions.
## Called by LabScenarioRunner; no scene-tree access.

## Evaluates all asserts in scenario against ctx (a Dictionary of system snapshots).
## Returns {id, passed: bool, failures: Array[String]}.
static func run_scenario(scenario: Dictionary, ctx: Dictionary) -> Dictionary:
	var failures: Array[String] = []
	for assert_variant in (scenario.get("asserts", []) as Array):
		var assertion: Dictionary = assert_variant as Dictionary
		var failure: String = _evaluate_assert(assertion, ctx)
		if failure != "":
			failures.append(failure)
	return {
		"id": String(scenario.get("id", "")),
		"passed": failures.is_empty(),
		"failures": failures,
	}

## Returns "" if assertion passes, or a failure description string if it fails.
static func _evaluate_assert(assertion: Dictionary, ctx: Dictionary) -> String:
	if assertion.has("need_lte"):
		var params: Dictionary = assertion["need_lte"] as Dictionary
		var need_id: String = String(params.get("need", ""))
		var threshold: float = float(params.get("value", 0.0))
		var needs_ctx: Dictionary = ctx.get("needs", {}) as Dictionary
		var actual: float = float(needs_ctx.get(need_id, 0.0))
		if actual > threshold:
			return "need_lte: %s = %.1f > %.1f" % [need_id, actual, threshold]
		return ""
	if assertion.has("need_gte"):
		var params: Dictionary = assertion["need_gte"] as Dictionary
		var need_id: String = String(params.get("need", ""))
		var threshold: float = float(params.get("value", 0.0))
		var needs_ctx: Dictionary = ctx.get("needs", {}) as Dictionary
		var actual: float = float(needs_ctx.get(need_id, 0.0))
		if actual < threshold:
			return "need_gte: %s = %.1f < %.1f" % [need_id, actual, threshold]
		return ""
	if assertion.has("save_field_exists"):
		var params: Dictionary = assertion["save_field_exists"] as Dictionary
		var path_str: String = String(params.get("path", ""))
		var save_ctx: Dictionary = ctx.get("save", {}) as Dictionary
		var migrated: Variant = save_ctx.get("migrated")
		if not (migrated is Dictionary):
			return "save_field_exists: no migrated save in ctx"
		var value: Variant = _get_nested(migrated as Dictionary, path_str)
		if value == null:
			return "save_field_exists: '%s' not found in migrated save" % path_str
		return ""
	if assertion.has("save_field_eq"):
		var params: Dictionary = assertion["save_field_eq"] as Dictionary
		var path_str: String = String(params.get("path", ""))
		var expected: Variant = params.get("value")
		var save_ctx: Dictionary = ctx.get("save", {}) as Dictionary
		var migrated: Variant = save_ctx.get("migrated")
		if not (migrated is Dictionary):
			return "save_field_eq: no migrated save in ctx"
		var actual: Variant = _get_nested(migrated as Dictionary, path_str)
		if actual != expected:
			return "save_field_eq: '%s' = %s, expected %s" % [path_str, str(actual), str(expected)]
		return ""
	if assertion.has("skill_level_gte"):
		var params: Dictionary = assertion["skill_level_gte"] as Dictionary
		var skill_id: String = String(params.get("skill", ""))
		var threshold: int = int(params.get("value", 0))
		var skills_ctx: Dictionary = ctx.get("skills", {}) as Dictionary
		var actual: int = int((skills_ctx.get(skill_id, {"level": 0}) as Dictionary).get("level", 0))
		if actual < threshold:
			return "skill_level_gte: %s = %d < %d" % [skill_id, actual, threshold]
		return ""
	if assertion.has("has_perk"):
		var perk_id: String = String(assertion["has_perk"])
		var perks_ctx: Array = ctx.get("perks", []) as Array
		if not perks_ctx.has(perk_id):
			return "has_perk: '%s' not in perks" % perk_id
		return ""
	if assertion.has("check_logged"):
		var check_id: String = String(assertion["check_logged"])
		var log_ctx: Array = ctx.get("check_log", []) as Array
		for entry_variant in log_ctx:
			var entry: Dictionary = entry_variant as Dictionary
			if String(entry.get("id", "")) == check_id:
				return ""
		return "check_logged: '%s' not found in check_log" % check_id
	return "unknown assert: %s" % JSON.stringify(assertion)

## Returns the value at a dot-separated path in a nested Dictionary, or null if missing.
static func _get_nested(d: Dictionary, path_str: String) -> Variant:
	var parts: PackedStringArray = path_str.split(".")
	var current: Variant = d
	for part in parts:
		if not (current is Dictionary):
			return null
		var cd: Dictionary = current as Dictionary
		if not cd.has(String(part)):
			return null
		current = cd[String(part)]
	return current
