# Plan: Step 17 - Discoverable QoL NPC and rumors

## Goal
Hear a rumor, find Manong Ben (hidden, conditional), do his favor quest, unlock and use jeepney fast travel between three stops. Rumors spread by gossip/radio/social_media, belief applies effects, corrections stop them.

## Files
- New: data/rumors/rumor_barker_knows_all_routes.json, rumor_poso_water_cutoff.json, rumor_store_credit_ending.json (light content; text in data/text/en.json)
- New: data/npcs/jeepney_barker_manong_ben.json (section 3.1 verbatim shape), data/quests/barker_lost_coin_purse.json, dialogue file for Ben
- New: scripts/rumors/rumor_logic.gd (static: spread step, belief, correction), scripts/rumors/rumor_system.gd (autoload RumorSystem)
- New: scripts/npc/discovery_logic.gd (static appear_when eval), scripts/world/fast_travel.gd (autoload FastTravel)
- Change: game_state.gd (rumors, unlocked_services), effect_runner.gd (start_rumor, unlock_service out of STUBBED_KEYS), event_bus.gd, npc_director.gd (hidden/discoverable visibility), data_validator.gd + tools/validate_data.py, project.godot (autoloads), tabing_ilog_test.tscn (Ben placement), debug_panel + data/debug/
## Schema sections
templates 3.1, 14, 1/2 (conditions/effects), quests-web section (for favor quest), 15 (`rumors` save key).

## Signals / autoloads
- EventBus: `rumor_started(id)`, `rumor_spread(id, reach: float)`, `rumor_believed(id)`, `rumor_corrected(id, correction_id)`, `service_unlocked(id)`, `fast_travel_requested(stop_id)`.
- Autoloads (after GameState/EffectRunner): RumorSystem, FastTravel.
- GameState.rumors: Array of `{id, reach, believed, corrected}`; `unlocked_services: Array[String]`; both in reset() (ready for Step 19 SaveManager).

## Ordered tasks
1. GameState fields + reset; tests.
2. RumorLogic: `spread_step(reach, spread_rate, channels, active_channels) -> float` (reach += spread_rate * sum of channel weights, clamp 0-1); `is_corrected`. Unit tests (radio/social faster than gossip).
3. RumorSystem: `start_rumor(id)`, `tick()` on `EventBus.hour_changed`, `believe(id)` runs effects_when_believed once, `correct(id, correction_id)` (only if in can_be_corrected_by; stops spread, no further belief). Wire EffectRunner `start_rumor`.
4. Hearing: Ben rumor heard via a bark/dialogue choice at a start_location; believing sets flag `heard_barker_rumor` via effects_when_believed.
5. Ben NPC data + DiscoveryLogic: while state `hidden`, NpcDirector shows him only when `appear_when` passes and player location in `locations`; on first sight run `reveal_effect` (state -> active).
6. Favor quest `barker_lost_coin_purse`: 2+ routes on different skills/stats + one no-requirement route, fail_forward on every check; on done run `unlock_on_favor.reward`.
7. EffectRunner `unlock_service` -> GameState.unlocked_services + signal.
8. FastTravel: `can_travel(service_id, stop_id)`, `travel(stop_id)` moves player via LocationService anchor (reuse debug_teleport handling path in district script); Ben dialogue choice opens focus-navigable stop list.
9. Validators: rumor schema, channels keys subset of {gossip, radio, social_media}, correction IDs, discovery/unlock_on_favor/services refs (quest exists, stops resolve).
10. Debug panel: start/correct rumor, force time 15:00 weekday.
11. Update cards: rumors.md interfaces, save-load.md (unlocked_services), locations-anchors.md (FastTravel), npc-lifecycle.md (hidden discoverable).

## Tests
test_rumor_logic, test_rumor_system (believe once, correction stops, rejected unknown correction), test_discovery_logic, test_fast_travel, test_manong_ben_flow (rumor -> appear -> quest done -> service -> travel), test_effect_runner/test_data_validator additions, test_game_state additions.

## Godot APIs to verify
None new expected (signals, Dictionary, NavigationServer3D already verified). Verify any ItemList/focus API used for the stop menu.

## Decisions (resolved with user, 2026-12-04)
- Fast-travel stops and Ben's location map to 3 existing Tabing-Ilog placeholders (tricycle_terminal, sari_sari_store, poso), not the unbuilt palengke_row/poblacion/jeepney_loop_poblacion.
- Travel is free for now; no pesos cost gating (no economy system yet).
- Player hears rumors via the existing NPC bark/dialogue trigger system, not a new rumor-mill prop.

## Risks / open questions
- `truth` enum, spread mechanics (what "reach" means, per-location vs global, when a heard rumor becomes believed) and correction IDs semantics are unspecified — use placeholders, flag in open-questions.md.
- Content of the 3 rumors and favor quest needs data-author pass + stereotype review.
