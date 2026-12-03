class_name BarkLogic
extends RefCounted
## Pure, static ambient-bark math (data_templates.md section 7). No autoload
## access — BarkDirector (scripts/dialogue/bark_director.gd) holds state and
## calls into this with an injected `matcher` Callable (ConditionEvaluator
## .evaluate in production) and an injected `roll` float (GameState.next_roll()
## in production, Decision 4) so line selection stays deterministic/testable,
## same pattern as ScheduleResolver.

## Returns whether a bark entry last fired at `last` game-minute is off
## cooldown at `now` (cooldown_min game-minutes must have elapsed). `last` is
## expected to default to a large negative sentinel for "never fired".
static func is_ready(last: int, now: int, cooldown_min: int) -> bool:
	return (now - last) >= cooldown_min

## Picks the first bark entry in `barks` whose `when` matches and is off
## cooldown (per `last_fired`, keyed by String(index) -> last-fired minute),
## then picks one of its `lines[]` via `roll` (expects [0,1), e.g.
## GameState.next_roll()). Returns {} if nothing matches/is ready/has lines.
static func pick_bark(barks: Array, matcher: Callable, last_fired: Dictionary, now_min: int, roll: float) -> Dictionary:
	for i in range(barks.size()):
		var entry: Dictionary = barks[i]
		if not matcher.call(entry.get("when")):
			continue
		var cooldown_min: int = int(entry.get("cooldown_min", 0))
		var last: int = int(last_fired.get(str(i), -2147483648))
		if not is_ready(last, now_min, cooldown_min):
			continue
		var lines: Array = entry.get("lines", [])
		if lines.is_empty():
			continue
		var line_index: int = clampi(int(roll * lines.size()), 0, lines.size() - 1)
		return {"index": i, "line_key": String(lines[line_index])}
	return {}
