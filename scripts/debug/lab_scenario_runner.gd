class_name LabScenarioRunner
extends Node
## Node under MechanicsLab. Loads lab_scenarios.json from DataRegistry,
## applies setup/actions via Needs/GameClock, runs LabScenarioLogic assertions,
## and emits EventBus.lab_scenario_result for each scenario.

const _LogicClass = preload("res://scripts/debug/lab_scenario_logic.gd")

## Systems whose `requires_system` key is not yet implemented — reported as SKIP.
const UNIMPLEMENTED_SYSTEMS: Array = ["economy", "jobs", "relationships", "build_mode", "activities"]
## save_field_exists/save_field_eq context key for the migration scenario.
var _save_ctx: Dictionary = {}

## Loads all scenarios from DataRegistry and runs them in order.
func run_all(lab: Node) -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("debug", "lab_scenarios")
	var scenarios: Array = data.get("scenarios", []) as Array
	for scenario_variant in scenarios:
		_run_one(scenario_variant as Dictionary, lab)

## Runs a single scenario: applies setup, builds ctx, evaluates, emits result.
func _run_one(scenario: Dictionary, lab: Node) -> void:
	var scenario_id: String = String(scenario.get("id", "unknown"))
	var requires: String = String(scenario.get("requires_system", ""))
	if requires != "" and UNIMPLEMENTED_SYSTEMS.has(requires):
		_emit_and_log(scenario_id, false, "SKIP", lab, true)
		return
	_apply_setup(scenario.get("setup", []) as Array)
	_apply_actions(scenario.get("actions", []) as Array)
	var ctx: Dictionary = _build_ctx()
	var result: Dictionary = _LogicClass.run_scenario(scenario, ctx)
	var passed: bool = bool(result.get("passed", false))
	var failures: Array = result.get("failures", []) as Array
	var detail: String = "OK" if passed else ", ".join(PackedStringArray(failures))
	_emit_and_log(scenario_id, passed, detail, lab, false)

## Applies setup[] steps: `set_need`, `load_fixture`, `set_skill_level`,
## `add_skill_xp`, `add_perk`, `set_stat`, `run_check`, and
## `invoke_set_skill_level` (uses GameState.set_skill_level for progression) are supported.
func _apply_setup(steps: Array) -> void:
	_save_ctx = {}
	var needs: Node = get_node("/root/Needs")
	for step_variant in steps:
		var step: Dictionary = step_variant as Dictionary
		if step.has("set_need"):
			var params: Dictionary = step["set_need"] as Dictionary
			var need_id: String = String(params.get("need", ""))
			var value: float = float(params.get("value", 0.0))
			needs.set_values({need_id: value})
		elif step.has("load_fixture"):
			var fixture_path: String = String(step["load_fixture"])
			if FileAccess.file_exists(fixture_path):
				var text: String = FileAccess.get_file_as_string(fixture_path)
				var parsed: Variant = JSON.parse_string(text)
				if parsed is Dictionary:
					_save_ctx["fixture"] = parsed as Dictionary
		elif step.has("set_skill_level"):
			var params: Dictionary = step["set_skill_level"] as Dictionary
			var skill_id: String = String(params.get("skill", ""))
			var level: int = int(params.get("level", 0))
			var state: Node = get_node("/root/GameState")
			state.skills[skill_id] = {"level": level, "xp": 0.0}
		elif step.has("add_skill_xp"):
			var params: Dictionary = step["add_skill_xp"] as Dictionary
			var skill_id: String = String(params.get("skill", ""))
			var amount: float = float(params.get("amount", 0.0))
			get_node("/root/GameState").add_skill_xp(skill_id, amount)
		elif step.has("add_perk"):
			get_node("/root/GameState").add_perk(String(step["add_perk"]))
		elif step.has("set_stat"):
			var params: Dictionary = step["set_stat"] as Dictionary
			get_node("/root/GameState").set_stat(String(params.get("stat", "")), int(params.get("value", 0)))
		elif step.has("run_check"):
			var check: Dictionary = step["run_check"] as Dictionary
			get_node("/root/ConditionEvaluator").evaluate({"check": check})
		elif step.has("invoke_set_skill_level"):
			var params: Dictionary = step["invoke_set_skill_level"] as Dictionary
			var skill_id: String = String(params.get("skill", ""))
			var level: int = int(params.get("level", 0))
			get_node("/root/GameState").set_skill_level(skill_id, level)

## Applies actions[] steps: `jump_hours` and `migrate` are supported.
func _apply_actions(actions: Array) -> void:
	var clock: Node = get_node("/root/GameClock")
	for action_variant in actions:
		var action: Dictionary = action_variant as Dictionary
		if action.has("jump_hours"):
			clock.jump_hours(int(action["jump_hours"]))
		elif action.has("migrate"):
			var fixture: Variant = _save_ctx.get("fixture")
			if fixture is Dictionary:
				_save_ctx["migrated"] = SaveLogic.migrate(fixture as Dictionary)

## Builds the ctx snapshot from live autoloads for assertion evaluation.
func _build_ctx() -> Dictionary:
	var needs: Node = get_node("/root/Needs")
	var needs_snapshot: Dictionary = {}
	for need_id in needs.need_ids():
		needs_snapshot[String(need_id)] = needs.get_value(String(need_id))
	var state: Node = get_node("/root/GameState")
	return {
		"needs": needs_snapshot,
		"save": _save_ctx,
		"skills": state.skills.duplicate(true),
		"perks": state.perks.duplicate(),
		"stats": state.stats.duplicate(true),
		"check_log": state.check_log.duplicate(true),
	}

func _emit_and_log(scenario_id: String, passed: bool, detail: String, lab: Node, skip: bool) -> void:
	var label: String
	if skip:
		label = ObjectLoader.get_text("lab.scenario.skip")
	elif passed:
		label = ObjectLoader.get_text("lab.scenario.pass")
	else:
		label = ObjectLoader.get_text("lab.scenario.fail")
	var line: String = "[%s] %s: %s" % [label, scenario_id, detail]
	lab.call("log_line", line)
	get_node("/root/EventBus").lab_scenario_result.emit(scenario_id, passed if not skip else false, label + ": " + detail)
