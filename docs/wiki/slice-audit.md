# Slice audit (Step 21)

## 1. check_all.sh
PASS: 606/606 tests, 1259 asserts, 74 scripts, 30.1s.

## 2. Stubbed effects/conditions (wait on stats/skills/jobs/economy, templates section 18)
- `scripts/core/effect_runner.gd:9-13` STUBBED_KEYS: unlock_district, add_skill_xp,
  add_stat, set_skill_level, add_growth_points, add_perk, start_job, promote_job,
  quit_job, fire_from_job, add_job_performance, add_title, add_pesos.
- `scripts/core/condition_evaluator.gd:11-14` STUBBED_KEYS: stat_gte, stat_lte,
  skill_gte, skill_lte, has_perk, job, job_performance_gte, has_title.
- `condition_evaluator.gd:225-230` `_get_stat_value`/`_get_skill_level` hardcode
  `return 0` pending the same system.
- No `/data/stats|skills|jobs` dirs exist yet — this is the Step 22+ system, not drift.

## 3. Validator sync
`tools/validate_data.py` and `scripts/core/data_validator.gd` deliberately duplicate
`STUBBED_EFFECT_KEYS` (Python has no autoload access) — kept in sync intentionally,
not out of sync. `tools/validate_data.py:4` header comment ("TODO: schema and
reference checks") is stale; real checks are built out below it. Low priority cleanup.

## 4. Spec-card drift
Spot-checked quests/webs, condition-effect, needs, reputation, city-state cards
against code: no drift found.

## 5. Save/GameState gaps
- `GameState.to_save()` (`scripts/core/game_state.gd:535`) already saves
  `npc_relationships`/`active_schedule_overrides` under `npcs.<id>`. Open-questions
  item for Step 14 reads as stale/resolved but is still unchecked — fix the checkbox.
- Confirmed still missing (matches open question, not new): stats, growth_points,
  skills, perks, titles, jobs, check_log (template section 18.9) — no backing
  GameState fields exist yet; blocked on the same stats/skills/jobs system.
- No hardcoded NPC names/dialogue/balance numbers found in scripts/ — content
  sourcing from /data JSON is clean.

## 6. open-questions.md classification (37 unchecked items)
- (a) Needs human decision: pesos/economy field, trust/influence/faction clamp
  ranges, `season.late_year` condition gap, `add_schedule_override` un-force
  mechanism, `clues_collected` count condition.
- (b) Tune in playtest: most Step 8/9/16/28/29/37 placeholder numbers — camera,
  movement, detection radii, debt sizes, crowd-density threshold.
- (c) Stereotype review (Filipino writers/reviewers): migrant-family NPCs (#70),
  Manong Ben (#81), vergara_rep (#83).
- (d) Can wait: trigger-volume/world-building items (#54, #55, #57, #58, #41, #42,
  #45, #53).

## Bottom line
No regressions, no drift, no hardcoded content. The only real gaps are the
stats/skills/jobs/economy system (effects, conditions, save fields all wait on
it) and a stale checkbox in open-questions.md. Everything else is either a
playtest-tuning value or a human/stereotype-review decision already tracked.
