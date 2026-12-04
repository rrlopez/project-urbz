class_name ScheduleResolver
extends RefCounted
## Pure, static schedule math (data_templates.md sections 0/3/16 pt 3). No
## autoload access — NpcDirector (scripts/npc/npc_director.gd) holds state and
## calls into this with an injected `matcher` Callable (ConditionEvaluator.evaluate
## in production) so override `when` conditions can be tested without autoloads.

## Parses "HH:MM" (or "24:00") into a minute-of-day int (0-1440).
static func parse_hhmm(text: String) -> int:
	var parts: PackedStringArray = text.split(":")
	return int(parts[0]) * 60 + int(parts[1])

## Returns whether minute falls within block's [from, to) range, wrapping past
## midnight when to <= from (e.g. "21:00" to "05:30"). "24:00" parses to 1440,
## which is always > any minute-of-day (0-1439), so a block ending at "24:00"
## simply never wraps.
static func block_contains_minute(block: Dictionary, minute: int) -> bool:
	var from_minute: int = parse_hhmm(String(block.get("from", "00:00")))
	var to_minute: int = parse_hhmm(String(block.get("to", "24:00")))
	if from_minute <= to_minute:
		return minute >= from_minute and minute < to_minute
	return minute >= from_minute or minute < to_minute

## Returns the highest-priority block (by block["_priority"], set by
## resolve_blocks) whose range contains minute, or {} on a gap (open question
## Q4: a gap means "no active block"; NpcDirector falls back to home_location).
## Ties (equal priority) are broken by later array index, so a later-layered
## add_blocks entry wins over an earlier one covering the same minute.
static func active_block(blocks: Array, minute: int) -> Dictionary:
	var best: Dictionary = {}
	var best_priority: int = -1073741824
	for i in range(blocks.size()):
		var block: Dictionary = blocks[i]
		if not block_contains_minute(block, minute):
			continue
		var priority: int = int(block.get("_priority", -1))
		if priority >= best_priority:
			best = block
			best_priority = priority
	return best

## Resolves npc's final block list for day_type (data_templates.md section 16
## pt 3): the highest-priority matching override with a replace_day_type for
## this day_type replaces the base schedule entirely; otherwise the base is
## npc.schedules[day_type], falling back to npc.schedules["weekday"] when that
## day type has no schedule of its own (open question Q3). Every matching
## override's add_blocks entries for this day_type are then layered on top,
## lowest-priority first, so a later/higher-priority block wins an overlap
## (active_block's tie-break). matcher(when_condition, override_id) -> bool
## decides which overrides match: the production matcher (built by NpcDirector)
## treats an override as matching when its id was force-activated via
## GameState.active_schedule_overrides (the `add_schedule_override` effect) OR
## its own `when` evaluates true via ConditionEvaluator; an override with no
## `when` at all (`when == null`) can only ever match by force-activation
## (Decision, docs/wiki/plans/step-14.md).
static func resolve_blocks(npc: Dictionary, day_type: String, matcher: Callable) -> Array:
	var overrides: Array = npc.get("schedule_overrides", [])
	var matching: Array = []
	for override_variant in overrides:
		var override: Dictionary = override_variant
		if matcher.call(override.get("when"), String(override.get("id", ""))):
			matching.append(override)
	matching.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("priority", 0)) > int(b.get("priority", 0)))

	var base: Array = []
	var replaced: bool = false
	for override in matching:
		if override.has("replace_day_type") and String(override["replace_day_type"]) == day_type:
			base = _annotate(override.get("blocks", []), int(override.get("priority", 0)))
			replaced = true
			break
	if not replaced:
		var schedules: Dictionary = npc.get("schedules", {})
		if schedules.has(day_type):
			base = _annotate(schedules[day_type], -1)
		elif schedules.has("weekday"):
			base = _annotate(schedules["weekday"], -1)

	var layered: Array = matching.duplicate()
	layered.reverse()
	for override in layered:
		if not override.has("add_blocks"):
			continue
		for add_block_variant in (override["add_blocks"] as Array):
			var add_block: Dictionary = add_block_variant
			if String(add_block.get("day_type", "")) == day_type:
				var annotated: Dictionary = add_block.duplicate()
				annotated["_priority"] = int(override.get("priority", 0))
				base.append(annotated)
	return base

## Returns a copy of blocks with "_priority" set on each entry, for active_block's tie-break.
static func _annotate(blocks: Array, priority: int) -> Array:
	var result: Array = []
	for block_variant in blocks:
		var copy: Dictionary = (block_variant as Dictionary).duplicate()
		copy["_priority"] = priority
		result.append(copy)
	return result
