# Plan: Step 18 - The Barangay Meeting

## Goal
Scripted event `barangay_meeting` (templates 13): once `web_act1_clearance` is done on a weekday, participants convene at basketball_court at 19:00; a funny/tense scene with choices gated on trust/influence/faction.residents/clue resolves to community_resists / deal_brokered / chaos, each with visible after-effects.

## Files
- New: data/events/barangay_meeting.json (spec-card shape verbatim + extra consequence effects per outcome), data/npcs/vergara_rep.json (+ schedule, minor dialogue stub), data/dialogue/barangay_meeting.json (scene), post-event dialogue branches in kapitan_gar/ka_dencio/lola_pacing dialogue files, keys in data/text/en.json
- New: scripts/events/event_logic.gd (static: trigger_passes, is_convene_time, pick_outcome), scripts/events/event_runner.gd (autoload EventRunner)
- Change: game_state.gd (`events_fired: Array[String]` + reset), effect_runner.gd + data_validator.gd (`play_event` out of STUBBED_KEYS, into known), event_bus.gd, project.godot (autoload after QuestRunner/NpcLifecycle), data_validator.gd + tools/validate_data.py (events schema), debug panel + data/debug/
## Schema sections
templates 13 (events), 1 (quest, day_type, trust_gte, influence_gte, faction, clue, flag), 2 (set_flag, play_event, city_delta, faction_delta, set_npc_state, move_npc_home, add_schedule_override, add_memory, start_rumor), 3 (NPC), dialogue section.

## Signals / autoloads
- EventBus: `scripted_event_started(id)`, `scripted_event_resolved(id, outcome_id)`.
- EventRunner listens to `minute_changed` (convene check) and `day_changed` (no-op re-arm); `play_event(id)` public.
- Re-fire guard: `GameState.events_fired`; checked before trigger, appended on start (not on resolve) so an abandoned scene cannot replay. Outcome flags stay as narrative flags only.

## Ordered tasks
1. GameState.events_fired + reset; test.
2. EventLogic: `trigger_passes(event, evaluator)`, `is_convene_time(event, total_minutes)` (HH:MM == clock minute-of-day), `pick_outcome(outcomes, evaluator) -> Dictionary` (first `when` that passes; `{}` passes). Unit tests incl. ordering and chaos fallback.
3. EventRunner: on minute_changed, for each unfired event: trigger passes AND convene time -> `play_event`. play_event: mark fired, emit started, `add_schedule_override` per participant to basketball_court (overrides authored in each NPC file, until_flag `barangay_meeting_done`), start dialogue `barangay_meeting`; on `dialogue_ended` for it -> pick_outcome, run effects via EffectRunner, set flag `barangay_meeting_done`, emit resolved.
4. EffectRunner `play_event` -> EventRunner.play_event (via EventBus request signal to avoid direct ref, matching existing pattern).
5. vergara_rep NPC: community-relations rep, polite PR-speak humor aimed at the company, not residents; home/schedule at existing locations only.
6. Meeting dialogue: opening (Kapitan stalls, rep's slideshow fails), choices gated: trust_gte 20 (rally residents), influence_gte 20 (broker terms), faction residents gte (Ka Dencio backs you), `any` of clue ids name_on_list/ledger_mismatch/stamp_source from web_act1_clearance (expose a detail); always one ungated choice. Choices set the input state only (e.g. add_trust/add_influence) so outcome `when` decides; no hardcoded result. Trigger fires the dialogue automatically at 19:00 as a cutscene regardless of player position (no location_entered dependency, matching the "hub" framing, not a go_to objective); participants get an 18:00 schedule override to basketball_court so they're visibly there first.
7. Outcome consequences (existing effects only):
   - community_resists: set_flag act2_path_resistance; city_delta community_cohesion +; faction_delta residents +; add_schedule_override ka_dencio -> basketball_court evening organizing block; Lola Pacing dialogue branch on flag.
   - deal_brokered: set_flag act2_path_deal; city_delta economic_health +, housing_security -, community_cohesion -; move_npc_home vergara_rep -> barangay hall area (existing location id); Kapitan dialogue branch on flag; faction_delta residents -.
   - chaos: set_flag act2_path_chaos; city_delta cohesion -; set_npc_state kapitan_gar "away" until_flag (placeholder); start_rumor (new data/rumors/rumor_meeting_brawl.json); Ka Dencio dialogue branch on flag.
   Exact city var IDs/amounts taken from data/city vars file; amounts are placeholders.
8. Validators: events schema (id, type == scripted_event, trigger condition, location exists, time HH:MM, participants exist, outcomes non-empty, last `when` empty, effects known).
9. Debug panel: force-complete web_act1_clearance, force 18:59 weekday, set trust/influence presets.
10. Update scripted-events.md Interfaces, save-load.md (events_fired as Step 19 save gap).

## Tests
test_event_logic, test_event_runner (no fire before quest done / weekend; fires once; does not re-fire next day), test_barangay_meeting_flow x3 (each outcome: flag, city var delta, NPC override/home/state, dialogue branch condition true), test_effect_runner (play_event), test_data_validator events cases, test_game_state.

## Godot APIs to verify
None new expected.

## Decisions made (no need to ask)
- Both trust_gte 20 and influence_gte 20 met -> community_resists wins (outcomes checked in template order; matches spec card's documented "first match wins").
- Dialogue fires as an automatic cutscene at 19:00 regardless of player location (no location_entered dependency); participants get a visible 18:00 schedule override to basketball_court.
- deal_brokered uses existing city vars only: economic_health +, housing_security -, community_cohesion -.
- Kapitan "away" state in chaos reuses existing npc_state "hidden" + until_flag (no new state value).

## Risks / open questions (already logged in open-questions.md, designed around)
- `clues_collected` count vs id: gate on specific clue ids only (name_on_list/ledger_mismatch/stamp_source).
- vergara_rep stereotype review queued for later, same as other minimal placeholder NPCs.
