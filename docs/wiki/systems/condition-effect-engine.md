# Spec card: condition-effect-engine

## Purpose
Shared ConditionEvaluator and EffectRunner used by all gameplay systems (dialogue, quests, schedules, jobs, needs, cultural refs) so content JSON can express logic without new code per feature.

## Data files and schema sections
Defined in `docs/design/UGNAYAN_data_templates.md` sections 1 (conditions), 2 (effects), 16 (implementation notes), 18.4-18.5 (stats/skills/jobs additions).

## Rules and numbers
- Condition nesting: `all`/`any`/`not` combinators wrapping a list/single condition (section 1).
- Condition keys (section 1, 18.4): `flag`/`not_flag`, `trust_gte`/`trust_lte`, `influence_gte`/`influence_lte`, `faction` (`{id, gte|lte}`), `city` (`{var, gte|lte}`), `npc_trait` (`{npc, trait, gte}`), `npc_state` (`{npc, is}`: active/hidden/relocated/gone), `npc_relationship` (`{npc, gte}`), `has_item`, `debt` (`{direction, npc, gte}`), `quest` (`{id, state}`: locked/available/active/done/failed), `clue`, `day_type`, `time_between` (`["HH:MM","HH:MM"]`), `season` (dry/fiesta/rainy/election), `chance` (0-1, seeded), `stat_gte`/`stat_lte`, `skill_gte`/`skill_lte`, `has_perk`, `job` (`{id, rank_gte}` or `{track}`), `job_performance_gte`, `has_title`, `check`.
- Effect keys (section 2, 18.4): `set_flag`, `add_trust`, `add_influence`, `faction_delta`, `city_delta`, `trait_delta`, `relationship_delta`, `add_debt` (direction/npc/size/note_key), `add_clue`, `start_quest`, `set_quest_state`, `set_npc_state` (with `until_flag`), `move_npc_home`, `spawn_npc`, `add_schedule_override`, `give_item`, `start_rumor`, `play_event`, `unlock_district`, `unlock_service`, `add_skill_xp`, `add_stat`, `set_skill_level`, `add_growth_points`, `add_perk`, `start_job`, `promote_job`, `quit_job`, `fire_from_job`, `add_job_performance`, `add_title`, `add_pesos`.
- Debt sizes: `small`/`medium`/`large`, each maps to a value in `/data/rules/debt_sizes.json`.
- Checks (section 18.5, soft/seeded): `score = skill_level + floor(stat / 2) + sum(modifiers)`; `chance = clamp(0.5 + 0.08 * (score - difficulty), 0.05, 0.95)`. Labels: Risky `< 0.35`, Even `<= 0.55`, Likely `<= 0.8`, Safe `> 0.8`. `fail_forward` is mandatory on every check.
- Effects for systems not yet built must stub with a clear log message instead of failing (prompt sequence Step 6).
- GameState holds: flags, trust, influence, faction standings, city variables, inventory (prompt sequence Step 6).
- Determinism: seed every `chance`/check roll from the save so reloading does not change outcomes (section 16 point 6).
- No single-skill gates on main-story goals: 2+ skill/stat routes plus 1 no-requirement route per goal (equal-weight rule, section 18.5, design brief 6A.3/section 7).

## Interfaces
- Autoload `ConditionEvaluator` (scripts/core/condition_evaluator.gd): `evaluate(cond) -> bool` (null/{}=true, dict=all keys pass, array=all pass, all/any/not nesting), `run_check(check: Dictionary, stat_val: int, skill_level: int) -> bool`. Live keys: flag/not_flag, trust_gte/lte, influence_gte/lte, faction, city, has_item, clue, day_type, time_between, season, chance, check, debt, npc_trait, memory, quest, npc_relationship (Step 14: `{npc, gte|lte}` via `GameState.get_relationship`). Not-yet-built-system keys (npc_state, stat_gte/lte, skill_gte/lte, has_perk, job, job_performance_gte, has_title) `push_warning` + return false. Unknown key: `push_error` + false.
- Autoload `EffectRunner` (scripts/core/effect_runner.gd): `run(effects: Array) -> void`, `run_one(effect: Dictionary) -> void`. Live: set_flag, add_trust, add_influence, faction_delta, city_delta, give_item, add_clue, add_debt, set_promise, trait_delta, add_memory, start_quest, set_quest_state, relationship_delta (Step 14: `GameState.add_relationship`, no clamp), add_schedule_override (Step 14: `GameState.add_schedule_override`, force-activates an NPC's named `schedule_overrides[]` id regardless of its own `when`; warns, never errors, if the npc or override id isn't found in data). All other s2/18.4 keys (incl. add_pesos) stub via print + `EventBus.effect_stubbed`, never error.
- `CheckMath` (scripts/core/check_math.gd, static): `score(skill_level, stat, mod_sum) -> int`, `chance(score, difficulty) -> float`, `label(chance) -> String`.
- GameState (scripts/core/game_state.gd): flags, trust, influence, factions, city, inventory, clues, rng_seed, roll_counter; funcs set_flag/has_flag/add_item/item_count/get_faction/get_city/set_city/next_roll()/reset(). No clamping ranges yet (open question).
- EventBus additions: `flag_set(flag_id, value)`, `city_var_changed(var_id, value)`, `effect_stubbed(effect_key)`.

## Required tests
- At least 15 sample conditions and effects, PASS/FAIL printed to console (Step 6 requirement).
- `all`/`any`/`not` nesting cases.
- Stub effects log clearly instead of erroring when their target system doesn't exist yet.
- Check score/chance formula matches worked examples; fail path always runs `fail_forward`.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 1, 2, 16, 18.4, 18.5
- docs/design/UGNAYAN_prompt_sequence.md Prompt 6 (Condition and effect engine), Step 14 reference
- docs/design/UGNAYAN_design_brief.md section 6A.3
