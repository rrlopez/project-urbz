# Step 6 plan: condition and effect engine
Goal: ConditionEvaluator + EffectRunner autoloads and an extended GameState, per data templates s1, s2, s16, s18.4, s18.5. No quest/NPC/job systems.

## Files
- change scripts/core/game_state.gd (currently empty stub, already autoloaded as GameState)
- create scripts/core/condition_evaluator.gd (autoload ConditionEvaluator), scripts/core/effect_runner.gd (autoload EffectRunner), scripts/core/check_math.gd (class CheckMath, static, pure)
- change project.godot [autoload]: add ConditionEvaluator, EffectRunner after GameState (order: EventBus, GameClock, Needs, GameState, ConditionEvaluator, EffectRunner, InputDevice)
- change scripts/core/event_bus.gd: add flag_set(flag_id: String, value: bool), city_var_changed(var_id: String, value: float), effect_stubbed(effect_key: String) (s16 point 5 names)
- create tests/unit/test_check_math.gd, test_condition_evaluator.gd, test_effect_runner.gd, test_game_state.gd
- create scenes/debug/condition_effect_demo.tscn + scripts/debug/condition_effect_demo.gd (prints PASS/FAIL, >=15 cases)

## GameState fields (typed)
flags: Dictionary[String,bool]; trust: int; influence: int; factions: Dictionary; city: Dictionary; inventory: Dictionary (item_id -> qty); clues: Dictionary; rng_seed: int; roll_counter: int.
Funcs: set_flag(id, v=true), has_flag(id)->bool, add_item(id, qty), item_count(id)->int, get_faction(id)->int, get_city(var)->float, next_roll()->float (RandomNumberGenerator seeded with hash([rng_seed, roll_counter]) then counter++), reset() for tests. Emit EventBus.flag_set / city_var_changed. No clamping ranges invented (see open questions).

## ConditionEvaluator
- evaluate(cond: Variant) -> bool: null/{} -> true; Dictionary with multiple keys -> all keys must pass; Array -> all.
- all/any/not combinators recursive; per-key handler via match.
- Live keys: flag, not_flag, trust_gte/lte, influence_gte/lte, faction{id,gte|lte}, city{var,gte|lte}, has_item, clue, day_type (GameClock.get_day_type()), time_between (GameClock.get_minute_of_day(); support wrap past midnight), season (ClockMath.season(...) strip "season." prefix), chance (GameState.next_roll() < p).
- Stubbed keys (no system yet) return false + push_warning("[ConditionEvaluator] stub: <key>"): npc_trait, npc_state, npc_relationship, debt, quest, stat_gte/lte, skill_gte/lte, has_perk, job, job_performance_gte, has_title. Unknown key: push_error, false.
- check key in a condition: delegates to run_check and returns success bool.
- run_check(check: Dictionary, stat_val:int, skill_level:int) -> bool: CheckMath for score/chance, modifiers via evaluate(when), roll via GameState.next_roll(); runs EffectRunner.run(success or fail_forward). push_error if fail_forward missing. Stat/skill levels default 0 until stats system exists (getter funcs isolated for later).

## CheckMath (static, pure)
score(skill_level, stat, mod_sum)->int = skill + floori(stat/2.0) + mods; chance(score, difficulty)->float = clampf(0.5+0.08*(score-difficulty),0.05,0.95); label(chance)->String: risky <0.35, even <=0.55, likely <=0.8, safe else.

## EffectRunner
- run(effects: Array) -> void in order; run_one(effect: Dictionary) via match.
- Live: set_flag, add_trust, add_influence, faction_delta, city_delta, give_item{id,qty}, add_clue.
- add_pesos: stub (no wallet field in GameState requirement) - see OQ.
- All other s2/s18.4 keys: _stub(key, payload) -> print("[EffectRunner] STUB <key>: <payload> (system not built yet)") + EventBus.effect_stubbed. Never error. Unknown key: push_warning.

## Ordered tasks
1. CheckMath + test_check_math (formula worked examples, label boundaries 0.35/0.55/0.8, clamp).
2. GameState fields/funcs + test (flags, items, seeded roll reproducible after reset with same seed).
3. EventBus signals.
4. ConditionEvaluator + tests: each live key, all/any/not nesting (s1 example JSON verbatim), stub key returns false without crash.
5. EffectRunner + tests: live effects mutate GameState; every stub key runs without error; check with forced roll -> success list vs fail_forward list.
6. Autoload registration; demo scene printing PASS/FAIL (>=15 cases incl. nesting, check+fail_forward).
7. bash tools/check_all.sh passes.

## Godot APIs to verify (verify-api)
RandomNumberGenerator.seed/randf; hash(); typed Dictionary[String,bool] syntax (Godot 4.4+, check project version); clampf/floori; push_warning; GUT assert_* used already in repo.

## Open questions (add to open-questions.md)
- `need_lt` used in s18.5 modifier example but not listed in s1/s18.4 keys: support it (via Needs) or not?
- GameState pesos/wallet field not in Step 6 list; stub add_pesos or add field?
- Trust/influence/faction/city ranges and clamping unspecified.
- debt_sizes.json does not exist yet; add_debt stays a stub.
- Seed source: no save system yet; default rng_seed constant until Step for save-load.
- season "late_year" from ClockMath has no condition value in s1.
