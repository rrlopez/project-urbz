# Status

## Current step
Prompt sequence Step 15 done (NPC lifecycle: states, life events, world rules, vacancies).

## Last completed
Step 15: new autoload `NpcLifecycle` (scripts/npc/npc_lifecycle.gd) + pure helper
`scripts/npc/lifecycle_logic.gd` run once per `day_changed`: per-NPC `life_events`
(once each), global `world_rules.json` rules (`cooldown_days`/`once`), vacancy fills
(`vacancies.json`: `when_vacant_for_days`/`fill_from`/`select_by`), and `until_flag`
returns to `active` (immediate on `flag_set` + a daily sweep). De-stubbed the
`npc_state` condition and `set_npc_state`/`move_npc_home`/`spawn_npc` effects in
ConditionEvaluator/EffectRunner/both validators. New GameState fields `npc_states`,
`npc_home_overrides`, `spawned_npcs`, `world_rules_fired`, `life_events_fired`,
`vacancy_days`, `filled_vacancies` (+ get/set_npc_state, set_npc_home, spawn_npc/
is_spawned); EventBus gained `npc_state_changed`/`npc_spawned`/`npc_home_changed`/
`debug_lifecycle_tick_requested`. `NpcDirector` now gates scheduling on
`state == "active"` and spawns/despawns individual NPCs on those signals. New optional
NPC field `absence_bark_key` (not in the design doc) drives a bark from a same-district
NPC when one goes non-active. Authored `data/rules/world_rules.json`
(`new_migrants_after_typhoon`), `data/rules/vacancies.json` (`barangay_captain` role),
life_events on `lola_pacing`/`kapitan_gar`, and new NPCs `kapitan_replacement_a`,
`migrant_family_a`/`migrant_family_b` (minimal placeholders, no schedules yet). F1
debug panel gained 5 buttons (Lola hospitalized/recovers, Gar scandal, debug typhoon,
run daily rules now) driven by `data/debug/lifecycle_demos.json`, making all three
Prompt 15 demo cases reachable end to end. `bash tools/check_all.sh` passes
(469/469 tests, up from 439/439).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md (Prompt 16 onward).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels; fix before any step adds per-row interaction. See open-questions.md.
- `avoid_public_blocks` trait modifier is not wired into schedule resolution (no "public" block field yet); `go_to`/`use_object` quest objectives and `bullying_court`'s `fail_state.followup_quest` (needs Step 17+ rumors) have no real in-game trigger/target; warn or test-drive directly, never crash.
- New migrant-family NPCs are minimal placeholders (no characterization/dialogue/schedules yet); flagged for a stereotype review once they get real content. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`, `bullying_court` followup quest), and new Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism now fixed as a bark but field not in design doc, double-spawn no-op placeholder, vacancy candidate ranking/`select_by` granularity unspecified, `relocated` state semantics beyond a home move unspecified, migrant-family NPCs need schedules + stereotype review) — all to tune/decide in playtest or with the user.
