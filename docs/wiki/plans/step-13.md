# Step 13 plan: Quest runner and the clearance web
Goal: QuestRunner autoload (states locked/available/active/done/failed; objectives go_to, talk_to, have_item, choice, use_object, wait_until; day timers with on_expire), Quests tab in Kuwaderno, web validator warning, and `web_act1_clearance` with 3 route nodes completable end to end.

## Files
- New: scripts/quests/quest_runner.gd (autoload `QuestRunner`: listens to EventBus, owns transitions), scripts/quests/quest_logic.gd (static, pure: `objective_met(obj, event, payload) -> bool`, `next_state(...)`, `timer_expired(timer, start_day, today) -> bool`, `web_route_warnings(web, nodes) -> PackedStringArray`).
- New data: data/quests/web_act1_clearance.json, clearance_shortcut_matibag.json, clearance_longcut_clinic.json, clearance_sidedoor_stamps.json (section 5 shape; `clearance_gar_favor` listed in the s.5 example is omitted, see Open q.). Dialogue files for the clerk / Matibag office / clinic talk_to beats; en.json keys (titles, objective text, clue/suspense/comedy text).
- Change: game_state.gd (`quest_states`, `quest_progress`, `quest_timers` + reset), event_bus.gd, condition_evaluator.gd (`quest` live), effect_runner.gd (`start_quest`, `set_quest_state` live), data_validator.gd + tools/validate_data.py, scripts/ui/kuwaderno.gd (+ .tscn: 5th tab), project.godot (autoload), scripts/debug/condition_effect_demo.gd (stub expectations).
- Wiki: systems/quests-webs.md Interfaces, status.md, open-questions.md.

## Data / schema sections
Templates s.1 (`quest` condition), s.2 (`start_quest`, `set_quest_state`, add_clue/add_debt/give_item/set_flag), s.5 (web, node, timers, objectives), s.6 (side quest; runner supports `available_when`, `solutions[].effects`, `fail_state`, `ripple` structurally only; no side quest authored this step), s.8 (clues/debts), s.10 (`stamped_clearance` item exists), s.15 save shape (quests), s.18.5 (check/fail_forward).

## Signals and autoloads
EventBus new: `quest_state_changed(quest_id: String, state: String)`, `quest_objective_completed(quest_id: String, objective_id: String)`, `quest_timer_expired(quest_id: String, timer_id: String)`, `quest_choice_made(choice_id: String)` (see Open q.2). Objective hooks on existing signals: go_to <- LocationService location-entered signal (verify exact name in location_service.gd), talk_to <- `npc_talk_requested`/`dialogue_ended`, use_object <- `action_finished(object_id, action_id)`, have_item/wait_until <- re-evaluated on `minute_changed` + item/flag changes, timers <- `day_changed`. QuestRunner autoload registered after GameState/ConditionEvaluator/EffectRunner.

## Ordered tasks
1. GameState quest fields + `get_quest_state(id)` (default `locked`) + `set_quest_state(id, state)` emitting signal; include in reset(). Test.
2. QuestLogic pure helpers + unit tests (each objective type, timer expiry on day N vs N-1, web warnings).
3. ConditionEvaluator `quest` key; EffectRunner `start_quest` (available/locked -> active, starts timers at current day) and `set_quest_state`; remove from stub lists in both scripts, validator and demo.
4. QuestRunner: on data load and on any state signal, locked -> available when `requires` passes; objectives complete in order; all done -> run `on_complete`, mark done, process `unlocks` (only if target id is a quest; others ignored, Open q.4); on node done, if web's done-node count >= `min_nodes_to_clear` set web done and sibling active nodes stay as-is (Open q.5). Timers: on day_changed run `on_expire` once, then mark node failed (Open q.6).
5. Validator (both): quest ids/refs exist, objective types in the allowed 6 (+ the other s.5 types warned as unsupported), `delivers` has clue+suspense+comedy, web warning when node `route_type`s < 2 distinct or no node with empty `requires`; every `check` has `fail_forward`.
6. Content: three nodes (outline below); run validate_data.py.
7. Kuwaderno "Quests" tab: one focusable Button row per active/done/failed quest (title_key, state, current objective text, days left on timers); refresh on quest signals; update kuwaderno test.
8. `bash tools/check_all.sh`.

## Clearance web outline (from design brief s.7 lines 286-289; text TBD by narrative rules)
- shortcut_matibag: requires met_kapitan_gar + influence_gte 1 (s.5 verbatim); go_to office, choice accept_stamp/walk_away. Clue name_on_list, suspense followed_after_visit (flag being_followed), comedy stamp_pad_runs_dry. Effects per s.5 (item, +2 influence, medium debt to rex_matibag).
- longcut_clinic: requires {} (the no-requirement route); talk_to sol_camacho, use_object x2 (clinic favor, chair-setting), wait_until next day. Clue ledger page mismatch (id `ledger_mismatch`, proposed), suspense/comedy ids TBD; effects: item, add_trust, relationship/memory for Sol.
- sidedoor_stamps: requires talk to jun_jun_pacheco (flag); go_to clerk, have_item pesos-or-flag, talk_to clerk. Clue stamp origin (`stamp_source`, proposed), comedy stamps sold by the piece; effects: item, flag, small debt to clerk.

## Tests
test_quest_logic.gd, test_quest_runner.gd (transitions incl. failed via timer), test_clearance_web.gd (each route completes from fresh state, asserts distinct clues/debts/flags and stamped_clearance owned), validator cases (single route type warning, missing no-req route, bad objective type), kuwaderno Quests tab test, condition/effect cases.

## Godot APIs to verify
TabContainer adding a tab via child node + set_tab_title; Button focus_mode/grab_focus in VBoxContainer; Dictionary.get default; signal connect with bound args (Callable.bind) for multi-arity handlers.

## Risks
Missing world content: no matibag office, clinic or clerk location and no rex_matibag/clerk NPC data exist (tabing_ilog.json has only 6 locations). Stub lists in 3 places. Kuwaderno tab index shifts break tests.

## Decisions (user-approved, replacing the open questions above)
1. New locations + NPCs: add new minimal location entries to tabing_ilog.json (Matibag's office, the clinic, the clerk's stall) and new NPC files `rex_matibag.json` and a new stamp clerk NPC (`clerk_ningning.json`), matching existing conventions.
2. `choice` objectives: add an optional `choice_id` field to dialogue options; selecting one emits `quest_choice_made(choice_id)`. Document in dialogue spec card and data templates.
3. Sidedoor payment: model as a small debt owed to the clerk (kuwaderno debts system), not pesos/items.
4. `unlocks` referencing an id that isn't a known quest/web/node: validator warning (not error); runtime ignores unknown unlock targets silently.
5. Web goal `barangay_clearance`: represented by the player owning `stamped_clearance` (shared item, given by whichever route's `on_complete` fires first). Once the web reaches `min_nodes_to_clear`, any other node still `active`/`available` is moved to `locked` (moot, not failed).
6. Timers: only `clearance_shortcut_matibag` gets a timer (the "being followed" suspense beat, 2 days) backing the comedy/suspense beat; on expire the node is marked `failed` after running `on_expire` effects. The other two nodes have no timer (matches the s.5 example, which shows timers as optional).
7. 4th node `clearance_gar_favor` from the design-brief example: omitted this step, per Prompt 13's explicit three nodes.
8. Route diversity check: since nodes have no `skill` field, the validator's "2+ routes using different skills/stats" rule is approximated as 2+ distinct `route_type` values among a goal's nodes, plus at least one node with an empty `requires`.
