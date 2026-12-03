# Spec card: stats-skills

## Purpose
Progression layer below jobs: six core stats say who the character is, 17 skills say what they've learned, perks build identity. No global player level — progress shows through stats, skills, perks, job rank, titles, home upgrades and reputation.

## Data files and schema sections
`/data/stats/stats.json` (section 18.1): `min: 1`, `max: 10`, `creation: { baseline: 2, trait_bonus: 2, free_points: 4 }`, `trait_to_stat` map (masipag→sipag, palakaibigan→pakikisama, matalino→talino, matapang→tapang), and a `stats` array of 6 (`sipag`, `diskarte`, `pakikisama`, `talino`, `tapang`, `tibay`) each with gameplay `effects` (e.g. `work_performance_bonus_per_point`, `price_discount_per_point`).
Growth, `/data/stats/growth.json` (section 18.1): `sources` (`skill_milestone` at levels 3/6/9 = 1 point once per level, `job_promotion` = 1, `major_quest` = 1); `spend: { cost_per_stat_point: 1, cannot_exceed_max: true, respec: "not_allowed" }`.
`/data/skills/skills.json` (section 18.2): `levels: { min: 0, max: 10 }`; tiers novice(0-2)/apprentice(3-4)/skilled(5-6)/expert(7-8)/master(9-10); `xp_to_next_level: [30,60,100,150,220,300,400,520,660,820]`; `mentor_required_above_level: 6`; `diminishing_returns: { full_value_actions_per_day: 3, reduced_multiplier: 0.25 }`; `rust: { enabled: false, after_days_unused: 60, xp_loss_per_week: 10 }`; 17 skills, each with `group` and `linked_stat`.
Unlocks `/data/skills/unlocks/<skill>.json` and perks `/data/skills/perks/<id>.json` (18.2-18.3): perk has `requires`, `exclusive_with`, `effects`.

## Rules and numbers
- Six stats 1-10 (Sipag/Diligence, Diskarte/Resourcefulness, Pakikisama/Rapport, Talino/Wit, Tapang/Courage, Tibay/Resilience).
- XP formula (18.2, tunable): `xp = base_xp * (1 + 0.05 * max(0, linked_stat - 3)) * (1 + talino_bonus) * diminishing_multiplier`. Log every XP gain to a debug panel.
- Checks (18.5): `score = skill_level + floor(stat / 2) + sum(modifiers)`; `chance = clamp(0.5 + 0.08 * (score - difficulty), 0.05, 0.95)`.
- Condition/effect keys (18.4): `stat_gte`/`stat_lte`, `skill_gte`/`skill_lte`, `has_perk`, `job`, `job_performance_gte`, `has_title`, `check` / `add_skill_xp`, `set_skill_level`, `add_stat`, `add_growth_points`, `add_perk`, `start_job`, `promote_job`, `quit_job`, `fire_from_job`, `add_job_performance`, `add_title`, `add_pesos`.
- Mentors (18.6): NPC file adds `skills` (levels) and `teaches` (`skill`, `up_to_level`, `requires`, `cost`, `lesson`); required for levels above 6.
- Player save additions (18.9): `stats`, `growth_points`, `skills: { id: { level, xp } }`, `perks`, `titles`, `jobs`, `check_log`.

## Interfaces
- GameState/PlayerStats: six stat values, skill `{level, xp}` map, Growth Points balance, perks, titles (per 18.9 shape above).
- Effects/conditions: listed above, part of EffectRunner/ConditionEvaluator (see systems/condition-effect-engine.md).
- Functions: TBD.

## Required tests
- Character creation applies baseline(2) + trait_bonus(2) + free_points(4) correctly.
- Skill XP gain follows the 18.2 formula and diminishing-returns cap (3 full-value actions/day, then 0.25x).
- Mentor requirement enforced above skill level 6.
- Growth Points earned at skill levels 3/6/9, job promotion, major quest; spend respects `cannot_exceed_max` and no respec.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 18.1-18.6, 18.9
- docs/design/UGNAYAN_design_brief.md sections 6A, 6A.1, 6A.2, 6A.6
- docs/design/UGNAYAN_prompt_sequence.md (stats/skills/perks step, after Prompt 12)
