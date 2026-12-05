class_name SideQuestLogic
extends RefCounted
## Pure, static side-quest math (data_templates.md section 6). No state, no
## autoload access — QuestRunner (scripts/quests/quest_runner.gd) holds the
## state and calls into this with an injected `matcher` Callable
## (ConditionEvaluator.evaluate in production), same pattern as QuestLogic.

## Returns whether `quest` (a side_quest entry) should be offered: its
## `available_when` condition passes.
static func is_available(quest: Dictionary, matcher: Callable) -> bool:
	return matcher.call(quest.get("available_when"))

## Returns whether `solution` (one of `quest.solutions[]`) can currently be
## picked: if it has a `hidden_until` flag name, that flag must be set
## (checked via `matcher.call({"flag": hidden_until})`); its own `requires`
## condition (if any) must also pass. The caller may pass a passive-mode
## matcher (wrapping evaluate(cond, true)) to suppress check side effects.
static func solution_allowed(solution: Dictionary, matcher: Callable) -> bool:
	var hidden_until: String = String(solution.get("hidden_until", ""))
	if not hidden_until.is_empty() and not matcher.call({"flag": hidden_until}):
		return false
	return matcher.call(solution.get("requires"))

## Returns the subset of `quest.solutions[]` currently pickable, per solution_allowed.
static func visible_solutions(quest: Dictionary, matcher: Callable) -> Array:
	var result: Array = []
	for solution_variant in quest.get("solutions", []):
		var solution: Dictionary = solution_variant
		if solution_allowed(solution, matcher):
			result.append(solution)
	return result

## Returns the indices of `ripples` (a side_quest's `ripple[]`) that are not
## yet in `fired_indices` and whose `when` condition now passes, so the caller
## can run their effects once each and record the index as fired.
static func pending_ripples(ripples: Array, fired_indices: Array, matcher: Callable) -> Array:
	var pending: Array = []
	for i in range(ripples.size()):
		if fired_indices.has(i):
			continue
		var ripple: Dictionary = ripples[i]
		if matcher.call(ripple.get("when")):
			pending.append(i)
	return pending
