class_name EventLogic
extends RefCounted
## Pure, static scripted-event math (data_templates.md section 13;
## systems/scripted-events.md). No autoload access — EventRunner
## (scripts/events/event_runner.gd) holds state and calls into this with an
## injected `matcher` Callable (ConditionEvaluator.evaluate in production),
## same pattern as SideQuestLogic/LifecycleLogic.

## Returns whether event's `trigger` condition currently passes.
static func trigger_passes(event: Dictionary, matcher: Callable) -> bool:
	return matcher.call(event.get("trigger"))

## Returns whether total_minutes' minute-of-day exactly matches event's
## "time" field ("HH:MM"), so the event convenes on the first matching tick.
static func is_convene_time(event: Dictionary, total_minutes: int) -> bool:
	var target_minute: int = ScheduleResolver.parse_hhmm(String(event.get("time", "00:00")))
	return total_minutes % 1440 == target_minute

## Returns the first outcomes[] entry whose `when` passes (data_templates.md
## section 13: checked top-to-bottom; an empty/missing `when` always passes,
## so the last entry acts as the catch-all default). Returns {} if somehow
## none match (empty or malformed outcomes array).
static func pick_outcome(outcomes: Array, matcher: Callable) -> Dictionary:
	for outcome_variant in outcomes:
		var outcome: Dictionary = outcome_variant
		if matcher.call(outcome.get("when")):
			return outcome
	return {}
