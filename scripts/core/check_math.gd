class_name CheckMath
extends RefCounted
## Pure, static math for soft seeded skill/stat checks (data templates 18.5).
## No state, no I/O.

## Returns the check score: skill_level + floor(stat / 2) + sum(modifiers).
static func score(skill_level: int, stat: int, mod_sum: int) -> int:
	return skill_level + floori(stat / 2.0) + mod_sum

## Returns the success chance for a given score vs. difficulty, clamped to 0.05..0.95.
static func chance(score_value: int, difficulty: int) -> float:
	return clampf(0.5 + 0.08 * float(score_value - difficulty), 0.05, 0.95)

## Returns the display label for a chance: "risky" (<0.35), "even" (<=0.55),
## "likely" (<=0.8), "safe" otherwise.
static func label(chance_value: float) -> String:
	if chance_value < 0.35:
		return "risky"
	if chance_value <= 0.55:
		return "even"
	if chance_value <= 0.8:
		return "likely"
	return "safe"
