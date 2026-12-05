class_name SkillMath
extends RefCounted
## Pure, static math for the stats/skills system (data_templates.md sections
## 18.2, 18.5). No state, no I/O — callers supply all runtime values.

## talino_bonus_per_point constant (matches data/stats/stats.json Talino effect).
const TALINO_BONUS_PER_POINT: float = 0.04
## Full-value actions per day before diminishing returns kick in.
const FULL_VALUE_ACTIONS: int = 3
## Multiplier applied once the daily action cap is exceeded.
const REDUCED_MULTIPLIER: float = 0.25
## Skill level at which a mentor is required (mentor_required_above_level).
const MENTOR_REQUIRED_ABOVE: int = 6
## Skill milestone levels that award a Growth Point.
const GP_MILESTONE_LEVELS: Array[int] = [3, 6, 9]

## Returns final XP gained for one action of skill_id.
## base_xp: raw amount the action grants.
## linked_stat: the skill's linked stat's current value (e.g. sipag for cooking).
## talino: player's Talino stat value.
## day_actions: how many times this skill was used today before this call
##   (0-indexed: 0 = first use today).
static func xp_gain(base_xp: float, linked_stat: int, talino: int, day_actions: int) -> float:
	var stat_mult: float = 1.0 + 0.05 * maxf(0.0, float(linked_stat) - 3.0)
	var talino_mult: float = 1.0 + float(talino) * TALINO_BONUS_PER_POINT
	var dim_mult: float = 1.0 if day_actions < FULL_VALUE_ACTIONS else REDUCED_MULTIPLIER
	return base_xp * stat_mult * talino_mult * dim_mult

## Returns the XP required to advance from level to level+1.
## Reads xp_to_next_level[level] from data/skills/skills.json via DataRegistry.
## Returns 9999 if level is out of range (at max level, never levels up).
static func xp_to_level_up(level: int) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var registry: Node = tree.root.get_node_or_null("DataRegistry") if tree != null else null
	if registry == null:
		push_warning("[SkillMath] xp_to_level_up: DataRegistry not available")
		return 9999
	var data: Dictionary = registry.get_entry("skills", "skills")
	var table: Array = data.get("xp_to_next_level", [])
	if level < 0 or level >= table.size():
		return 9999
	return int(table[level])

## Returns true if level > MENTOR_REQUIRED_ABOVE and mentor_unlocked is false.
static func mentor_required(level: int, mentor_unlocked: bool) -> bool:
	return level > MENTOR_REQUIRED_ABOVE and not mentor_unlocked

## Returns true if level is one of the GP milestone levels (3, 6, 9).
static func gp_milestone(level: int) -> bool:
	return GP_MILESTONE_LEVELS.has(level)

## Returns the check score: skill_level + floor(stat / 2) + modifiers.
static func check_score(skill_level: int, stat_value: int, modifiers: int) -> int:
	return skill_level + floori(float(stat_value) / 2.0) + modifiers

## Returns the success chance (0.05..0.95) for a score vs. difficulty.
static func check_chance(score: int, difficulty: int) -> float:
	return clampf(0.5 + 0.08 * float(score - difficulty), 0.05, 0.95)

## Returns the display label for a chance value.
## Risky <0.4, Even 0.4–0.6, Likely 0.6–0.8, Safe >0.8.
static func check_label(chance: float) -> String:
	if chance < 0.4:
		return "Risky"
	if chance <= 0.6:
		return "Even"
	if chance <= 0.8:
		return "Likely"
	return "Safe"
