# Step 21 plan: stats, skills, perks, save v2

## Goal
Six stats, 17 skills (XP/levels/diminishing returns/mentor gate), perks with exclusive choices,
Growth Points + Kuwaderno "Sarili" tab, real checks with tags on choices, save v2 + migration,
real 2+-route validator rule, retrofitted quests, Mechanics Lab Stats/Skills tab.

## Approved answers to open questions
- **talino_bonus** = 0.04 per Talino stat point (placeholder; value comes from stats.json).
- **No character creation screen.** New Game starts with 4 unspent Growth Points. Log deviation in
  open-questions.md.
- **Default starting trait** is `masipag` (sipag +2). Read from a config value. Lab has a control
  to change it. Applies sipag +2 at new game automatically.

## Split
**Step 21a** (commit after, then stop for user test): data, math, GameState, save v2, conditions/effects, validators, modifier lookup, Lab tab.
**Step 21b** (separate commit): Sarili tab, perk popup, dialogue tags + labels, quest retrofit.

---

## Step 21a — ordered tasks

### 0. Fixture first (before any code change)
- Save `tests/fixtures/saves/save_v1.json` by running `SaveLogic.build(GameState.to_save())` and
  writing the result to that path. The save_v1→v2 migration test must load this real file.

### 1. Data (templates 18.1–18.5)
- NEW `data/stats/stats.json` — 6 stats, each with `effects` block including `talino_bonus_per_point: 0.04` (Talino), `needs_decay_reduction_per_point` (Tibay); other effects registered but `active: false` as a placeholder. `creation: { baseline: 2, trait_bonus: 2, free_points: 4 }`. `trait_to_stat` map (masipag→sipag, palakaibigan→pakikisama, matalino→talino, matapang→tapang).
- NEW `data/stats/growth.json` — GP sources (skill_milestone at 3/6/9 = 1 each, job_promotion = 1, major_quest = 1); spend (cost_per_stat_point: 1, cannot_exceed_max: true, respec: false).
- NEW `data/skills/skills.json` — 17 skills from template lines 982-998, each with `group`, `linked_stat`, `xp_to_next_level` array (10 entries), `mentor_required_above_level: 6`. `diminishing_returns: { full_value_actions_per_day: 3, reduced_multiplier: 0.25 }`.
- NEW `data/skills/unlocks/cooking.json` — level unlocks for the out-of-quest example.
- NEW `data/skills/perks/thrifty_cook.json` + `inspired_cook.json` — mutual `exclusive_with`, one has a live effect (`needs_decay_reduction: { need: "gutom", amount: 0.1 }`).
- NEW `data/config/game_config.json` (or extend existing config if one exists) — `default_starting_trait: "masipag"`.
- Run `python3 tools/validate_data.py` after.

### 2. SkillMath (static)
- NEW `scripts/core/skill_math.gd` — static methods:
  - `xp_gain(base_xp, linked_stat, talino, day_actions) -> float`: applies 0.04/talino-point bonus, diminishing multiplier (3 full-value then 0.25x).
  - `xp_to_level_up(level) -> int`: reads from skills.json `xp_to_next_level[level]`.
  - `mentor_required(level) -> bool`: true if level >= 6 and `!mentor_unlocked`.
  - `gp_milestone(level) -> bool`: true if level in [3, 6, 9].
  - `check_score(skill_level, stat_value, modifiers) -> int`: `skill_level + floor(stat_value / 2) + modifiers`.
  - `check_chance(score, difficulty) -> float`: `clamp(0.5 + 0.08 * (score - difficulty), 0.05, 0.95)`.
  - `check_label(chance) -> String`: Risky (<0.4), Even (0.4–0.6), Likely (0.6–0.8), Safe (>0.8).
- NEW `tests/unit/test_skill_math.gd`.

### 3. StatMath (static)
- NEW `scripts/core/stat_math.gd` — static methods:
  - `apply_creation(trait_id, free_points_spent: Dictionary) -> Dictionary`: baseline 2 + trait +2 + free points, clamp 1–10.
  - `can_spend_gp(stat_value) -> bool`: stat < 10.
  - Reads `default_starting_trait` from config; raises an error log if unknown.
- NEW `tests/unit/test_stat_math.gd`.

### 4. ModifierLookup (static or small autoload)
- NEW `scripts/core/modifier_lookup.gd` — queries GameState stats/perks to return live modifier values:
  - `needs_decay_multiplier() -> float`: 1.0 − (GameState.get_stat("tibay") * tibay_decay_reduction_per_point).
  - `xp_talino_bonus() -> float`: GameState.get_stat("talino") * 0.04.
  - `active_perk_effects(perk_id) -> Dictionary`: returns the perk's `effects` dict if owned.
- NeedsSystem calls `ModifierLookup.needs_decay_multiplier()` on each decay tick (replace hardcoded 1.0).
- SkillMath.xp_gain receives talino via caller (GameState.get_stat("talino")); the lookup is the caller's job, not SkillMath's.

### 5. GameState additions
- Vars: `stats: Dictionary` (id→int), `growth_points: int`, `skills: Dictionary` (id→{level, xp}), `perks: Array[String]`, `titles: Array[String]`, `check_log: Array[Dictionary]`, `claimed_gp_milestones: Dictionary` (skill_id→[levels claimed]), `daily_action_counters: Dictionary` (skill_id→int).
- Methods: `get_stat(id) -> int`, `set_stat(id, v)`, `add_skill_xp(skill_id, base_xp)` (applies formula, diminishing, level-up, GP milestones, signals), `spend_growth_point(stat_id) -> bool`, `add_perk(id) -> bool` (reject exclusive), `add_title(id)`, `get_check_log() -> Array`.
- `_on_day_changed`: reset `daily_action_counters`; also apply new_game defaults if first day.
- `to_save` / `from_save` / `reset`: include all new fields + `mentor_unlocked: Dictionary` (skill_id→bool).
- EventBus signals: `skill_xp_gained(skill_id, amount, breakdown: Dictionary)`, `skill_level_up(skill_id, level)`, `perk_choice_available(skill_id, level, perk_ids: Array)`, `growth_points_changed(total: int)`.

### 6. SaveLogic — save v2
- `CURRENT_VERSION = 2`.
- `_MIGRATIONS[1]` (v1→v2): add `player.stats` (all 6 at baseline 2), `player.skills = {}`, `player.perks = []`, `player.titles = []`, `player.growth_points = 4`, `player.check_log = []`, `player.claimed_gp_milestones = {}`, `player.daily_action_counters = {}`, `player.mentor_unlocked = {}`.
- NEW `tests/unit/test_save_migration_v2.gd`: loads `tests/fixtures/saves/save_v1.json`, runs migrate, asserts all v2 fields present and correct.

### 7. ConditionEvaluator additions
- Replace `_get_stat_value` / `_get_skill_level` stubs with real `GameState.get_stat` / `GameState.skills[id].level`.
- Add: `stat_gte`, `stat_lte`, `skill_gte`, `skill_lte`, `has_perk`, `has_title`.
- `run_check`: compute score + chance, roll seeded RNG, append to `check_log`, honour retry (`after_days`, `or_if_score_improves`), call fail_forward branch on failure.
- NEW/update `tests/unit/test_condition_stats.gd`.

### 8. EffectRunner additions
- Add: `add_skill_xp`, `add_stat`, `add_growth_points`, `add_perk`, `add_title`.
- Remove each from `STUBBED_KEYS`.
- NEW/update `tests/unit/test_effect_stats.gd`.

### 9. Validator — real route rule
- `scripts/systems/quest_logic.gd`: replace route_type approximation (lines ~69-89) with: per goal, count routes whose `conditions` include a `check`, `skill_gte` or `stat_gte` key; extract skill/stat id from each; require ≥2 routes with *distinct* skill/stat ids, plus ≥1 route with no such condition; every `check` condition must have a `fail_forward` sibling.
- Derive route skill/stat from check block (key `skill` or `stat` inside the check params), not from a `route_type` label.
- Mirror same rule in `tools/validate_data.py`.
- Run `python3 tools/validate_data.py`; fix any existing quest data that fails.
- Update `tests/unit/test_route_rule.gd` (or new file) with pass/fail fixtures.

### 10. Mechanics Lab — Stats/Skills tab
- NEW `scripts/debug/lab_stats_tab.gd` (CanvasLayer child, focus-navigable):
  - Set any stat by id+value (SpinBox 1–10).
  - Set any skill level + XP (OptionButton for skill, SpinBox for level 0–10 and xp).
  - "Add XP" button: calls `GameState.add_skill_xp`, shows breakdown panel (base, talino bonus, diminishing factor, final).
  - "Preview check": inputs difficulty (SpinBox), shows score, chance %, label.
  - "Toggle mentor_unlocked" per skill (CheckButton): lifts/restores level 6 cap.
  - Starting trait selector (OptionButton, 4 choices) — calls StatMath.apply_creation.
- Register tab in `MechanicsLab` (scripts/debug/mechanics_lab.gd).
- NEW lab scenario `save_v1_to_v2_migration` in `data/debug/lab_scenarios.json`: loads save_v1.json via SaveLogic.migrate, asserts all v2 fields present.

### 11. Final check
- `bash tools/check_all.sh` — report summary line only.
- Commit as "step 21a: stats/skills/perks data, math, GameState, save v2, conditions/effects, modifier lookup, Lab tab".

---

## Step 21b — ordered tasks (separate commit, after user tests 21a)

1. Kuwaderno "Sarili" tab: show stats, skills, GP balance; GP spend buttons (call `GameState.spend_growth_point`).
2. Perk-choice popup (focus-navigable): fires on `perk_choice_available` signal; shows two perks with descriptions, blocks until chosen.
3. Dialogue `[Diskarte 5]` tags + Risky/Even/Likely/Safe label on check choices (scripts/ui/dialogue_box.gd).
4. Quest retrofit: clearance web + bullying_court get check variants with `fail_forward`; confirm validator green.
5. Out-of-quest example: cooking action grants XP, triggers perk popup at level milestone.
6. `bash tools/check_all.sh`; commit as "step 21b: Sarili tab, perk popup, dialogue tags, quest retrofit".

---

## Tests added/updated across both steps
test_skill_math, test_stat_math, test_condition_stats, test_effect_stats, test_save_migration_v2, test_route_rule — new.
test_clearance_web, test_bullying_court, test_quest_logic, test_condition_evaluator, test_save_logic, test_game_state — updated.

## Godot APIs to verify before coding
TabContainer focus for new lab tab; SpinBox/OptionButton signals; RichTextLabel/Button for choice tags (check docs/reference/godot-api-notes.md first).
