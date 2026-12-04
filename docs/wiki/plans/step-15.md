# Plan: Step 15 — Living world (NPC lifecycle, world rules, vacancies)

## Goal
NPC states (active/hidden/relocated/gone + until_flag), per-NPC `life_events`, daily `world_rules` (cooldown/once), `spawn_npc` + vacancy fill, one absence acknowledgment; three demos via F1 panel. Spec: systems/npc-lifecycle.md; templates s1, s2, s3, s13, s15, s16.

## Files
- Change: scripts/core/game_state.gd, event_bus.gd, condition_evaluator.gd, effect_runner.gd, data_validator.gd; tools/validate_data.py; scripts/npc/npc_director.gd; scripts/ui/debug_panel.gd + scenes/ui/debug_panel.tscn; data/text/en.json; data/npcs/lola_pacing.json, kapitan_gar.json; project.godot (autoload).
- Create: scripts/npc/npc_lifecycle.gd (autoload `NpcLifecycle`: daily life_events, world rules, vacancies, until_flag returns); scripts/npc/lifecycle_logic.gd (pure static helpers: rule_ready, vacancy_candidate); data/rules/world_rules.json; data/rules/vacancies.json; data/npcs/kapitan_replacement_a.json, migrant_family_a.json, migrant_family_b.json (+ schedules, starting_state "gone" until spawned); data/debug/lifecycle_demos.json (effect lists per demo button, same pattern as kuwaderno_samples); tests (below).

## State and signals
- GameState: `npc_states` {id: {state, until_flag, return_effects, event_id}}, `npc_home_overrides` {id: location}, `spawned_npcs` Array, `world_rules_fired` {rule_id: last_day}, `life_events_fired` {npc:event: true}, `vacancy_days` {role: int}, `filled_vacancies` {role: npc_id}. Funcs: `get_npc_state(id)` (seeds from `starting_state`, default active), `set_npc_state(id, state, until_flag, return_effects)`, `set_npc_home`, `spawn_npc(id)`, `is_spawned`. All new fields join the existing "not in s15 save shape" open item except `spawned_npcs` and state/location (which are in s15).
- EventBus: `npc_state_changed(npc_id: String, state: String)`, `npc_spawned(npc_id: String)`, `npc_home_changed(npc_id, location_id)`.

## Tasks (ordered, each testable)
1. GameState fields/funcs + EventBus signals; unit test seeding, set/get, spawn.
2. De-stub `npc_state` in ConditionEvaluator (`{npc, is}`); de-stub `set_npc_state`, `move_npc_home`, `spawn_npc` in EffectRunner (remove from stub lists in effect_runner.gd and data_validator.gd).
3. until_flag return: NpcLifecycle listens to `flag_set`; when flag true for an NPC's until_flag -> state active, run stored return_effects once, clear entry. Placeholder decision: immediate on flag-set (plus a daily sweep for flags set before load). Log in open-questions.
4. Life events: on `day_changed`, for each NPC (base + spawned) with `life_events`, fire any whose `when` passes, once per event id (placeholder: once-only; spec silent). return_effects are attached to any set_npc_state the event triggers.
5. World rules: on `day_changed`, evaluate `rules[]`; skip if `once` and fired, or `cooldown_days` not elapsed since last fire day; run effects, record day.
6. Vacancies: daily, for each NPC with `vacancy_role` whose state != active, increment `vacancy_days[role]` (reset when active / role filled). At `when_vacant_for_days`, if `select_by` passes, pick first `fill_from` id not active/already spawned (placeholder; s13 is per-role condition, ranking unspecified) and spawn it; record `filled_vacancies`.
7. NpcDirector: spawn_district/_update_npc skip NPCs whose state != active, and NPCs with starting_state "gone"/"hidden" not in spawned_npcs; on `npc_state_changed`/`npc_spawned`/`npc_home_changed` despawn or spawn that one NPC; home override used by npc_district.
8. Absence acknowledgment (pick one, smallest): a bark. When an NPC becomes non-active, NpcLifecycle emits existing `EventBus.npc_bark` from a same-district active NPC using a text key from the absent NPC's optional `absence_bark_key`. OPEN: field not in s3; alternative is a key in data/rules/world_rules.json. Ask user before adding field.
9. Data: lola_pacing life_event (template example; demo forces condition via debug flag effects since `typhoon_landfall` day type is unverified), kapitan_gar life_event `when {flag: gar_scandal}` -> set_npc_state gone, `vacancy_role: barangay_captain`; vacancies.json role; world_rules.json `new_migrants_after_typhoon` (verbatim from s13); new NPC files; en.json keys.
10. Debug panel: buttons "Lola hospitalized" / "Lola recovers" (set flag lola_recovered), "Gar scandal" (+ uses Jump Day x N to pass vacancy days), "Debug typhoon" (set typhoon_landfall_done); effects read from data/debug/lifecycle_demos.json. Plus a "Run daily rules now" button calling NpcLifecycle via EventBus signal `debug_lifecycle_tick_requested`.
11. Validators (GD + Python): life_events shape, world rule ids unique, cooldown_days int >= 0, once bool, vacancy fill_from/replacement_pool reference existing NPCs, set_npc_state state enum, spawn_npc target exists; double-spawn = runtime warn + no-op (placeholder).

## Tests
test_npc_lifecycle.gd: until_flag return runs return_effects once; cooldown blocks until elapsed; once never re-fires (incl. after state restore of world_rules_fired); spawn adds to spawned_npcs, double spawn no-op; vacancy fills only after N days and only when select_by passes; npc_state condition; three demo flows end to end (headless, driving day_changed). Validator tests for new shapes.

## Godot APIs to verify
None new expected (Signal.connect, Node.queue_free already used). Verify if adding Button nodes to debug_panel.tscn via text edit.

## Risks / Open questions
- Return timing, absence mechanism, double-spawn (already in open-questions.md) — placeholders above.
- Vacancy candidate ranking and whether `select_by` is per-candidate are unspecified.
- Do life events repeat? Placeholder once. `relocated` semantics beyond move_npc_home unspecified (treat as not scheduled at home district).
- New NPC fields (`absence_bark_key`) and roles `barangay_captain` need user OK; `typhoon_landfall` day type may not exist in clock.
- Writer review of migrant family characterization (stereotype flag rule).
