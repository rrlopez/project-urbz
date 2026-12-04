# Step 14 plan: Side quest bullying_court
Goal: author `bullying_court` exactly per templates s.6, playable end to end: 4 solutions (one hidden), reveal, joke, fail follow-up, ripple; NPCs tonyo_bully + teacher_maam_rosario; live `relationship_delta`, `npc_relationship`, `add_schedule_override`.

## Files
- New: scripts/quests/side_quest_logic.gd (static, pure: `is_available`, `visible_solutions(quest, matcher)`, `solution_allowed(sol, matcher)`, `pending_ripples(quest, fired, matcher)`). Side-quest handling added to existing QuestRunner (same state vocabulary, same signals, no new autoload); `type == "side_quest"` branches away from node/web logic.
- New data: data/quests/bullying_court.json (s.6 verbatim, except `available_when` key, Open q.1), data/npcs/tonyo_bully.json, data/npcs/teacher_maam_rosario.json, data/dialogue/tonyo_bully_court.json, data/dialogue/teacher_maam_rosario_court.json; en.json keys (title, setup, reveal, 4 opt labels, joke, all dialogue lines).
- Change: game_state.gd (`npc_relationships`, `active_schedule_overrides`, `side_quest_ripples_fired` + reset), event_bus.gd, condition_evaluator.gd, effect_runner.gd, npc_director.gd (matcher wrap), data_validator.gd + tools/validate_data.py, condition_effect_demo.gd (stub lists), jun_jun_pacheco.json (add `plays_after_school` override; quest giver link, Open q.4).
- Wiki: quests-webs.md, condition-effect-engine.md, npc-schedules.md, npc-traits-memory.md, status.md, open-questions.md.

## Data / schema sections
Templates s.1 (quest, trust_gte, flag, faction, npc_relationship), s.2 (trait_delta, relationship_delta, add_trust, add_influence, set_flag, city_delta, add_schedule_override, start_rumor stays STUB), s.6, s.16 (schedule_overrides), s.15 save shape (new GameState fields, Open q.6).

## Signals and autoloads
EventBus new: `relationship_changed(npc_id: String, value: int)`, `schedule_overrides_changed(npc_id: String)` (NpcDirector re-resolves that NPC). Reuses `quest_state_changed`, `quest_choice_made` (dialogue `choice_id` picks a solution: `<quest_id>:<solution_id>`, Open q.3), `flag_set`/`trust_changed`/`faction_changed` re-check available_when, fail_state, ripple.

## Mechanism decisions (proposed, need approval)
- Relationship: `GameState.npc_relationships[npc_id] -> int` (default 0), `get_relationship`/`add_relationship`; condition `npc_relationship: {npc, gte|lte}` mirroring `npc_trait`. No clamp (consistent with unresolved clamping q.).
- Schedule override: `GameState.active_schedule_overrides[npc_id] -> Array[String]`; effect appends id (idempotent) and emits signal. NpcDirector matcher becomes `func(when, ovr_id)`: true if id is force-active OR `when` evaluates true. ScheduleResolver change: pass override id to matcher only (pure, tested). Override entries in NPC data need a `when`; force-only ones use `{"flag": "never_auto_<id>"}`? Rejected: instead allow `when` omitted = not auto-active (validator: ok). Open q.5.

## Ordered tasks
1. GameState fields + getters/adders + signals; reset. Test.
2. ConditionEvaluator `npc_relationship` live; EffectRunner `relationship_delta`, `add_schedule_override` live (payload validated: npc + override_id exist on that NPC else push_warning). Remove from stub lists in 3 places. Tests.
3. ScheduleResolver/NpcDirector override-id matcher; tests for forced override and signal-triggered re-resolve.
4. SideQuestLogic + tests. QuestRunner: locked->available on available_when; `start_quest` -> active; solution pick (from `quest_choice_made`) checks requires and `hidden_until` (flag of that name must be set), runs effects, sets done (unless fail_state already true); fail_state.when true while active/done -> state failed, `start_quest(followup_quest)` if that quest exists else warn (Open q.2); ripple: each entry fires once when `when` true, tracked in `side_quest_ripples_fired`.
5. NPCs: tonyo_bully (tier, faction residents, home tabing_ilog loc, weekday/weekend schedules at basketball_court/poso/sari_sari_store, traits incl. `bitter`, override `plays_at_court`); teacher_maam_rosario (schedule barangay_hall/sari_sari_store, override `court_patrol` at basketball_court). No school location (Open q.7).
6. Dialogue: tonyo file covers find_tonyo, listen_to_backstory (reveal -> add_clue `tonyo_backstory`), offer_help_or_deal, threat option (sets flag `player_tries_threatening_tonyo`, then escalate choice), recruit_two_older_kids/run_pickup_game_truce; teacher file covers find_teacher, persuade_teacher, teacher_intervenes. Joke line in both routes' beats. Humane, sympathetic Tonyo; flag stereotype risks.
7. Quest JSON + en.json; validate_data.py.
8. Validators: side_quest required fields (id, type, giver, title_key, setup_key, reveal.id + clue_text_key, solutions 1+, comedy_beat_key), unique solution ids, npc/location refs (giver, actors, location, effect npcs), override_id exists on target NPC, fail_state.followup_quest unknown = warning, any `check` in requires needs fail_forward (none in s.6). Tests.
9. `bash tools/check_all.sh`.

## Tests
test_side_quest_logic.gd, test_bullying_court.gd (each of 4 solutions from fresh state; requires gating; hidden solution invisible until flag; fail_state -> failed + followup attempt; ripple fires once and Jun-Jun override active), relationship/override condition-effect cases, schedule tests for both NPCs and forced overrides, validator cases.

## Godot APIs to verify
Callable with 2 args in sort/lambda; Array.has on typed arrays; Dictionary.get default.

## Risks
`arrival_first_week` quest doesn't exist, so the quest is never available without a stub/flag. One-dialogue-per-NPC limit blocks giving Jun-Jun a second dialogue. Matcher signature change touches NpcDirector tests.

## Open questions
1. `relationship_delta_gte: 0` is no documented key. Proposal: author as `{ "npc_relationship": { "npc": "jun_jun_pacheco", "gte": 0 } }` (giver implied); record in open-questions.md.
2. `court_gang_rumor` followup quest is undefined (rumors Step 17). Proposal: validator warning; runtime warns and skips.
3. Solution selection trigger: proposal reuse dialogue `choice_id` = `bullying_court:<solution_id>`.
4. `arrival_first_week` missing: author a minimal placeholder quest, or set it done in tests only? Need decision. Also Jun-Jun's giver dialogue vs one-dialogue limit.
5. Override `when` optional (force-only overrides) vs a sentinel flag condition.
6. New GameState fields not in s.15 save shape.
7. Teacher with no school location: use barangay_hall as placeholder, or add data-only `tabing_ilog_school`?
8. `steps` arrays: treated as dialogue beat labels only (no runtime objectives), since s.6 gives no objective schema.
