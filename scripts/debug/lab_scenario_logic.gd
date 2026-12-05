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
	return "unknown assert: %s" % JSON.stringify(assertion)
