# Spec card: npc-lifecycle

## Purpose
NPCs that come and go: hospital stays, scandals, replacements, migrants arriving after a disaster — driven by per-NPC life events and global daily world rules, with a visible acknowledgment of absence.

## Data files and schema sections
- NPC file life events (`/data/npcs/<id>.json`, section 3): `life_events` array of `{ id, when (condition), effects, return_effects }`; `starting_state` (`active`, `hidden`, `relocated`, `gone`); `vacancy_role` (string, optional) + `replacement_pool` (array of NPC ids, optional).
- Global rules (`/data/rules/world_rules.json`, section 13): `rules` array of `{ id, when (condition), effects, cooldown_days?, once? }`, evaluated daily.
- Vacancy system (`/data/rules/vacancies.json`, section 13): `roles.<role_id>` = `{ when_vacant_for_days, fill_from (NPC ids), select_by (condition) }`. Shared with the jobs system's rank promotion vacancies ([[jobs]]).
- Effects (section 2): `set_npc_state: { npc, state, until_flag? }`, `move_npc_home: { npc, location }`, `spawn_npc: "<npc_id>"`.
- Condition (section 1): `npc_state: { npc, is }` where `is` is one of `active`, `hidden`, `relocated`, `gone`.
- Save shape (section 15): `npcs.<id>.state`, `npcs.<id>.location`; top-level `spawned_npcs` array (ids of NPCs created at runtime, not in the base roster).
- Event bus (section 16 implementation note): emit `npc_state_changed`.

## Rules and numbers
- Four states: `active`, `hidden`, `relocated`, `gone`. `starting_state` seeds an NPC's state if the save has no entry yet.
- `set_npc_state` with `until_flag` returns the NPC to `active` (running `return_effects`) once that flag is set — exact trigger point (flag-set time vs. next day check) is OPEN.
- `move_npc_home` changes `home_location`/current location without changing state.
- `spawn_npc` adds an NPC id to the roster at runtime (`spawned_npcs`); the target NPC file must already exist in `/data/npcs/`.
- World rules run once per day (`EventBus.day_changed`), each gated by its `when` condition; `cooldown_days` blocks re-firing for N days after it fires; `once: true` fires at most one time ever.
- Vacancy: when an NPC holding `vacancy_role` is not `active` for `when_vacant_for_days` consecutive days, fill the role from `fill_from`, narrowed by `select_by`.
- Visual acknowledgment of absence (design intent, no numbers given): an empty-chair prop at the NPC's usual location, or a line from another NPC — exact mechanism is OPEN (see open-questions.md).

## Interfaces
- GameState (scripts/core/game_state.gd): `npc_states` `{id: {state, until_flag, return_effects, event_id}}`, `npc_home_overrides` `{id: location}`, `spawned_npcs` Array, `world_rules_fired` `{rule_id: last_day}`, `life_events_fired` `{"npc:event": true}`, `vacancy_days` `{role: int}`, `filled_vacancies` `{role: npc_id}`. Functions: `get_npc_state(id)` (seeds from `starting_state`, default `active`), `get_npc_state_entry(id)`, `set_npc_state(id, state, until_flag, return_effects)`, `set_npc_home(id, location)`, `get_npc_home(id)`, `spawn_npc(id)` (also sets state active), `is_spawned(id)`.
- ConditionEvaluator (scripts/core/condition_evaluator.gd): `npc_state` is live (`{npc, is}`).
- EffectRunner (scripts/core/effect_runner.gd): `set_npc_state`, `move_npc_home`, `spawn_npc` are live.
- NpcLifecycle autoload (scripts/npc/npc_lifecycle.gd) + pure helper `scripts/npc/lifecycle_logic.gd` (`rule_ready`, `vacancy_candidate`): on `EventBus.day_changed` runs life_events (once each), world_rules.json (cooldown/once), vacancy fills; on `EventBus.flag_set` returns an `until_flag`'d NPC to active immediately (plus a daily sweep); emits an absence bark (existing `npc_bark` signal) using an NPC's optional `absence_bark_key` when it goes non-active.
- NpcDirector (scripts/npc/npc_director.gd): gates scheduling/spawn on `GameState.get_npc_state(id) == "active"`; spawns/despawns an individual NpcCharacter on `npc_state_changed`/`npc_spawned`/`npc_home_changed`.
- EventBus: `npc_state_changed(npc_id, state)`, `npc_spawned(npc_id)`, `npc_home_changed(npc_id, location_id)`, `debug_lifecycle_tick_requested` (F1 "run daily rules now" button).
- Uses: [[npc-schedules]] (an NPC not `active` is not scheduled), [[npc-traits-memory]] (`trait_delta`/memory in `return_effects`), [[jobs]] (shared vacancy resolver, though not yet cross-wired to job promotion vacancies).
- Hidden/discoverable visibility pattern (Step 17, section 3.1 `discovery`, see systems/rumors.md): a QoL NPC starts `starting_state:
  "hidden"` like any other hidden NPC, but instead of a `life_events`/`until_flag` return, `NpcDirector` reveals it the first time the
  player enters one of its `discovery.locations` while `discovery.appear_when` passes (`DiscoveryLogic.should_reveal`, pure), via
  `EventBus.location_entered` — the same not-yet-emitted-by-anything-in-game signal `QuestRunner` already relies on for `go_to`
  objectives (open question, unchanged by this). Revealing it sets `GameState`'s lifecycle state to `"active"` and runs
  `discovery.reveal_effect` exactly once (a reused `discovered_<npc_id>` flag, not a new save field).

## Required tests
- `set_npc_state` to `hidden` with `until_flag`, then setting that flag, returns the NPC to `active` and runs `return_effects` exactly once.
- A world rule with `cooldown_days` does not re-fire until the cooldown elapses; one with `once: true` never fires twice even across saves.
- `spawn_npc` adds the NPC to `spawned_npcs` and it becomes visible/schedulable; spawning the same id twice is a no-op or warns (OPEN: not specified which).
- Vacancy resolver fills a role from `fill_from` only after `when_vacant_for_days` and only to a candidate matching `select_by`.
- The three demonstration cases from Prompt 15 (Lola Pacing hospitalized and returns, Kapitan Gar vanishes/replaced, migrant family arrives after a debug typhoon flag) each work end to end via the debug panel.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 1 (`npc_state` condition), 2 (`set_npc_state`/`move_npc_home`/`spawn_npc` effects), 3 (`starting_state`, `life_events`, `vacancy_role`, `replacement_pool`), 13 (world rules, vacancy system), 15 (save shape), 16 (event bus signal)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 15
