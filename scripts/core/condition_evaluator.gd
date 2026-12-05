class_name ConditionEvaluatorAutoload
extends Node
## Autoload. Evaluates the shared condition language (data templates section 1,
## extended by 18.4) against GameState/GameClock/Needs. A condition is null,
## an empty Dictionary (always true), a Dictionary with one or more keys
## (all keys must pass), or an Array (every element must pass). Combinators
## `all`/`any`/`not` nest recursively. Keys for systems not built yet are
## stubbed: they push_warning and return false rather than crash.

## Condition keys with no backing system yet; always false, with a warning.
## job/job_performance_gte remain stubbed until Step 24 (jobs).
const STUBBED_KEYS: PackedStringArray = [
	"job", "job_performance_gte",
]

## When true, `check` conditions compute pass/fail but do NOT run success/fail_forward
## effects (used by QuestRunner.recheck_all to avoid state mutations during unlock polling).
var _passive_eval: bool = false

## Evaluates any condition shape (null/Dictionary/Array) and returns whether it passes.
## Pass passive=true to suppress check effects (e.g. during quest recheck_all).
func evaluate(cond: Variant, passive: bool = false) -> bool:
	_passive_eval = passive
	return _eval(cond)

## Internal recursive evaluator that reads _passive_eval rather than resetting it.
func _eval(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is Array:
		for entry in cond:
			if not _eval(entry):
				return false
		return true
	if cond is Dictionary:
		var dict: Dictionary = cond
		if dict.is_empty():
			return true
		for key in dict.keys():
			if not _evaluate_key(String(key), dict[key]):
				return false
		return true
	push_error("[ConditionEvaluator] unsupported condition shape: %s" % [cond])
	return false

## Evaluates a single "key: value" pair of a condition Dictionary.
func _evaluate_key(key: String, value: Variant) -> bool:
	match key:
		"all":
			return _eval(value)
		"any":
			for entry in (value as Array):
				if _eval(entry):
					return true
			return false
		"not":
			return not _eval(value)
		"flag":
			return get_node("/root/GameState").has_flag(String(value))
		"not_flag":
			return not get_node("/root/GameState").has_flag(String(value))
		"trust_gte":
			return get_node("/root/GameState").trust >= int(value)
		"trust_lte":
			return get_node("/root/GameState").trust <= int(value)
		"influence_gte":
			return get_node("/root/GameState").influence >= int(value)
		"influence_lte":
			return get_node("/root/GameState").influence <= int(value)
		"faction":
			return _evaluate_threshold_dict(value, "id", get_node("/root/GameState").get_faction)
		"city":
			return _evaluate_threshold_dict(value, "var", get_node("/root/GameState").get_city)
		"has_item":
			return get_node("/root/GameState").item_count(String(value)) > 0
		"service_unlocked":
			return get_node("/root/GameState").is_service_unlocked(String(value))
		"clue":
			return get_node("/root/GameState").clues.has(String(value))
		"debt":
			return _evaluate_debt(value as Dictionary)
		"quest":
			return _evaluate_quest(value as Dictionary)
		"npc_trait":
			return _evaluate_npc_trait(value as Dictionary)
		"npc_relationship":
			return _evaluate_npc_relationship(value as Dictionary)
		"npc_state":
			return _evaluate_npc_state(value as Dictionary)
		"memory":
			return _evaluate_memory(value as Dictionary)
		"day_type":
			return get_node("/root/GameClock").get_day_type() == String(value)
		"time_between":
			return _evaluate_time_between(value as Array)
		"season":
			return _evaluate_season(String(value))
		"chance":
			return get_node("/root/GameState").next_roll() < float(value)
		"stat_gte":
			return _evaluate_stat_threshold(value as Dictionary, true)
		"stat_lte":
			return _evaluate_stat_threshold(value as Dictionary, false)
		"skill_gte":
			return _evaluate_skill_threshold(value as Dictionary, true)
		"skill_lte":
			return _evaluate_skill_threshold(value as Dictionary, false)
		"has_perk":
			return (get_node("/root/GameState").perks as Array).has(String(value))
		"has_title":
			return (get_node("/root/GameState").titles as Array).has(String(value))
		"check":
			return _evaluate_check_key(value as Dictionary)
		_:
			if STUBBED_KEYS.has(key):
				push_warning("[ConditionEvaluator] stub: %s" % key)
				return false
			push_error("[ConditionEvaluator] unknown condition key: %s" % key)
			return false

## `debt`: value is {"direction": "owed_to_player"|"owed_by_player", "npc": ..., "gte": n}
## (data_templates.md section 1); true when GameState.debt_total(direction, npc) >= n.
func _evaluate_debt(value: Dictionary) -> bool:
	var direction: String = String(value.get("direction", ""))
	var npc: String = String(value.get("npc", ""))
	var total: int = get_node("/root/GameState").debt_total(direction, npc)
	return total >= int(value.get("gte", 0))

## `quest`: value is {"id": ..., "state": ...} (data_templates.md section 1);
## true when GameState.get_quest_state(id) equals state.
func _evaluate_quest(value: Dictionary) -> bool:
	var id: String = String(value.get("id", ""))
	var state: String = String(value.get("state", ""))
	return get_node("/root/GameState").get_quest_state(id) == state

## `npc_trait`: value is {"npc": ..., "trait": ..., "gte"|"lte": n} (data_templates.md
## section 1); true when GameState.get_trait(npc, trait) passes the threshold.
func _evaluate_npc_trait(value: Dictionary) -> bool:
	var npc: String = String(value.get("npc", ""))
	var trait_id: String = String(value.get("trait", ""))
	var current: float = get_node("/root/GameState").get_trait(npc, trait_id)
	if value.has("gte"):
		return current >= float(value["gte"])
	if value.has("lte"):
		return current <= float(value["lte"])
	push_error("[ConditionEvaluator] npc_trait condition missing gte/lte: %s" % [value])
	return false

## `npc_relationship`: value is {"npc": ..., "gte"|"lte": n} (data_templates.md
## section 1; authored as `{"npc": ..., "gte"|"lte": n}` — Decision 1,
## docs/wiki/plans/step-14.md, resolving the design doc's undocumented
## `relationship_delta_gte` shorthand); true when GameState.get_relationship(npc)
## passes the threshold.
func _evaluate_npc_relationship(value: Dictionary) -> bool:
	var npc: String = String(value.get("npc", ""))
	var current: int = get_node("/root/GameState").get_relationship(npc)
	if value.has("gte"):
		return current >= int(value["gte"])
	if value.has("lte"):
		return current <= int(value["lte"])
	push_error("[ConditionEvaluator] npc_relationship condition missing gte/lte: %s" % [value])
	return false

## `npc_state`: value is {"npc": ..., "is": ...} (data_templates.md section 1,
## "active"/"hidden"/"relocated"/"gone"); true when GameState.get_npc_state(npc)
## equals is.
func _evaluate_npc_state(value: Dictionary) -> bool:
	var npc: String = String(value.get("npc", ""))
	var is_state: String = String(value.get("is", ""))
	return get_node("/root/GameState").get_npc_state(npc) == is_state

## `memory`: value is {"npc": ..., "tag": ...} (data_templates.md section 4);
## true when GameState.has_memory(npc, tag).
func _evaluate_memory(value: Dictionary) -> bool:
	var npc: String = String(value.get("npc", ""))
	var tag: String = String(value.get("tag", ""))
	return get_node("/root/GameState").has_memory(npc, tag)

## Shared helper for `faction`/`city`: value is {id_key: id, "gte"|"lte": n}; getter(id) returns the current value.
func _evaluate_threshold_dict(value: Dictionary, id_key: String, getter: Callable) -> bool:
	var current: float = float(getter.call(String(value.get(id_key, ""))))
	if value.has("gte"):
		return current >= float(value["gte"])
	if value.has("lte"):
		return current <= float(value["lte"])
	push_error("[ConditionEvaluator] %s condition missing gte/lte: %s" % [id_key, value])
	return false

## `time_between`: ["HH:MM", "HH:MM"], true when the clock's minute-of-day falls in the
## range, wrapping past midnight when the end time is earlier than the start time.
func _evaluate_time_between(range_value: Array) -> bool:
	if range_value.size() != 2:
		push_error("[ConditionEvaluator] time_between expects [start, end]: %s" % [range_value])
		return false
	var start_minute: int = _parse_hhmm(String(range_value[0]))
	var end_minute: int = _parse_hhmm(String(range_value[1]))
	var now: int = get_node("/root/GameClock").get_minute_of_day()
	if start_minute <= end_minute:
		return now >= start_minute and now <= end_minute
	return now >= start_minute or now <= end_minute

## Parses "HH:MM" into a minute-of-day int.
func _parse_hhmm(text: String) -> int:
	var parts: PackedStringArray = text.split(":")
	return int(parts[0]) * 60 + int(parts[1])

## `season`: value is one of dry/fiesta/rainy/election/late_year (ClockMath.season's
## "season." prefix stripped before comparing).
func _evaluate_season(value: String) -> bool:
	var game_clock: Node = get_node("/root/GameClock")
	var date: Dictionary = ClockMath.date_from_day(
		game_clock.get_day_index(), game_clock.tuning.start_month, game_clock.tuning.start_day
	)
	var season_key: String = ClockMath.season(date.month, date.day)
	return season_key.trim_prefix("season.") == value

## `check`: runs the soft seeded check using real stat/skill values and returns success.
## In passive mode (_passive_eval=true) always returns false — checks require an active
## player attempt and must not influence unlock polling or solution_allowed gating.
func _evaluate_check_key(check: Dictionary) -> bool:
	if _passive_eval:
		return false
	var stat_val: int = _get_stat_value(String(check.get("stat", "")))
	var skill_level: int = _get_skill_level(String(check.get("skill", "")))
	var success: bool = run_check(check, stat_val, skill_level)
	# Log the result.
	var check_id: String = String(check.get("id", ""))
	if not check_id.is_empty():
		var day: int = get_node("/root/GameClock").get_day_index()
		var log_entry: Dictionary = {
			"id": check_id, "day": day,
			"result": "success" if success else "fail_forward"
		}
		get_node("/root/GameState").check_log.append(log_entry)
	return success

## Runs a soft seeded check (data templates 18.5): computes score/chance, rolls via
## GameState.next_roll(), runs the success or fail_forward effects, and returns success.
## stat_val/skill_level default to 0 until the stats/skills system exists.
## Only call this in active (non-passive) mode; _evaluate_check_key returns false early
## in passive mode so this is never reached via evaluate(cond, true).
func run_check(check: Dictionary, stat_val: int, skill_level: int) -> bool:
	var mod_sum: int = 0
	for modifier_variant in check.get("modifiers", []):
		var modifier: Dictionary = modifier_variant
		if _eval(modifier.get("when")):
			mod_sum += int(modifier.get("add", 0))
	var difficulty: int = int(check.get("difficulty", 0))
	var score: int = CheckMath.score(skill_level, stat_val, mod_sum)
	var chance_value: float = CheckMath.chance(score, difficulty)
	var roll: float = get_node("/root/GameState").next_roll()
	var success: bool = roll < chance_value
	var effect_runner: Node = get_node("/root/EffectRunner")
	if success:
		effect_runner.run(check.get("success", []))
	else:
		if not check.has("fail_forward"):
			push_error("[ConditionEvaluator] check '%s' has no fail_forward" % String(check.get("id", "")))
		effect_runner.run(check.get("fail_forward", []))
	return success

## `stat_gte`/`stat_lte`: value is {"stat": id, "value": n}.
func _evaluate_stat_threshold(value: Dictionary, is_gte: bool) -> bool:
	var stat_id: String = String(value.get("stat", ""))
	var threshold: int = int(value.get("value", 0))
	var current: int = get_node("/root/GameState").get_stat(stat_id)
	return current >= threshold if is_gte else current <= threshold

## `skill_gte`/`skill_lte`: value is {"skill": id, "value": n}.
func _evaluate_skill_threshold(value: Dictionary, is_gte: bool) -> bool:
	var skill_id: String = String(value.get("skill", ""))
	var threshold: int = int(value.get("value", 0))
	var skills: Dictionary = get_node("/root/GameState").skills
	var current: int = int((skills.get(skill_id, {"level": 0}) as Dictionary).get("level", 0))
	return current >= threshold if is_gte else current <= threshold

## Returns the player's current value for stat_id from GameState.
func _get_stat_value(stat_id: String) -> int:
	return get_node("/root/GameState").get_stat(stat_id)

## Returns the player's current level for skill_id from GameState.
func _get_skill_level(skill_id: String) -> int:
	var skills: Dictionary = get_node("/root/GameState").skills
	return int((skills.get(skill_id, {"level": 0}) as Dictionary).get("level", 0))
