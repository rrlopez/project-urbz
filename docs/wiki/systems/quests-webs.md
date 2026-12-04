# Spec card: quests-webs

## Purpose
Narrative graph structure (hubs + node webs, not a line) with the equal-weight rule, so every goal has multiple viable routes and each route delivers a clue, suspense and a laugh.

## Data files and schema sections
`/data/quests/`, web schema at data-templates section 5:
```json
{ "id": "web_act1_clearance", "type": "web", "hub_in": "hub_first_week_end", "hub_out": "hub_barangay_meeting",
  "nodes": ["clearance_shortcut_matibag", "clearance_longcut_clinic", "clearance_sidedoor_stamps", "clearance_gar_favor"],
  "goal": "barangay_clearance", "min_nodes_to_clear": 1 }
```
Node schema (section 5): `id`, `type: "quest_node"`, `route_type` (shortcut/longcut/sidedoor), `district`, `title_key`, `requires` (condition), `objectives` (`go_to`, `talk_to`, `have_item`, `choice`, `wait_until`, `use_object`, `collect_clue`, `survive_event`, `persuade`), `delivers: { clue, suspense, comedy }`, `on_complete` (effects), `timers`, `unlocks`. Timer example: `{ "id", "days", "on_expire": [effects] }`.
Side quest schema (section 6, `bullying_court`): `giver`, `available_when`, `setup_key`, `reveal` (`clue_text_key`, `how`), `solutions` (array of `{ id, requires, steps, effects, hidden_until }`), `comedy_beat_key`, `fail_state` (`when`, `followup_quest`), `ripple` (`when` → effects).

## Rules and numbers
- Story is a graph of nodes (scene/quest/discovery), not a straight line (design brief 7; section 5).
- Hubs are big set pieces everyone passes through (Barangay Meeting, Fiesta, Landfall). Between hubs: a web of about 5-8 nodes with several entrances.
- Route types: **shortcut** (faster, riskier, leaves a debt/secret), **longcut** (slower, gains relationships/clues), **sidedoor** (odd, often comedic, reveals a clue).
- **Equal-weight rule:** every route node `delivers` one clue, one suspense beat, one comedy beat (section 5). Mirrored in `.claude/rules/narrative-writing.md`.
- Validator requirement (`.claude/rules/data-json.md`, section 18.5): every goal needs 2+ routes using different skills/stats, plus one no-requirement route; every `check` has `fail_forward` (see systems/condition-effect-engine.md).
- Quest states: `locked`, `available`, `active`, `done`, `failed` (section 1 `quest` condition).
- Side quests: 2-3 solutions, one clue/reveal, one joke, consequences for NPC traits, routines and reputation (section 6).
- First web to author (Step 13): `web_act1_clearance` — 3 nodes (shortcut via Atty. Matibag's office, longcut via clinic favors, sidedoor via a stamp clerk), each with its own clue, suspense beat and comic beat.

## Interfaces
- Autoload `QuestRunner` (scripts/quests/quest_runner.gd, registered after GameState/
  ConditionEvaluator/EffectRunner): the single writer of GameState's quest fields.
  `start_quest(id)` (locked/available -> active; inits objective progress and starts
  any declared timers), `force_state(id, state)` (raw override; "done"/"failed" also
  run timer cleanup, and for "done", `unlocks` + the parent web's clear check —
  neither runs `on_complete`, which only fires via natural objective completion),
  `recheck_all()` (re-evaluates every locked quest/web's `requires`, promoting to
  "available"). Listens to EventBus (`flag_set`/`trust_changed`/`influence_changed`/
  `faction_changed` -> `recheck_all`; `npc_talk_requested`/`action_finished`/
  `quest_choice_made`/`location_entered` -> matches the current objective of every
  available/active quest_node via `QuestLogic.objective_met`; `minute_changed` polls
  `have_item` objectives; `day_changed` polls `wait_until` objectives and timer expiry).
- Pure logic: `QuestLogic` (scripts/quests/quest_logic.gd, static): `objective_met(obj, event)`
  (go_to/talk_to/have_item/choice/use_object/wait_until — the 6 types QuestRunner
  drives; `collect_clue`/`survive_event`/`persuade` are schema-legal but unsupported,
  validator-warned not erred), `next_state(current, trigger)`, `timer_expired(timer,
  start_day, today)`, `web_route_warnings(web, nodes)` (Decision 8: approximates the
  equal-weight rule as 2+ distinct `route_type`s plus one empty-`requires` node).
- Quest log UI: Kuwaderno's Quests tab (systems/kuwaderno.md) — one focusable Button
  row per active/done/failed quest_node (title, state, current objective, timer days left).
- Uses: `ConditionEvaluator`'s `quest` condition (`{id, state}`) and `EffectRunner`'s
  `start_quest`/`set_quest_state` effects (both delegate to QuestRunner) for `requires`/
  `on_complete`/`timers.on_expire`.
- EventBus signals: `quest_state_changed(quest_id, state)`, `quest_objective_completed
  (quest_id, objective_id)`, `quest_timer_expired(quest_id, timer_id)`,
  `quest_choice_made(choice_id)` (from a dialogue choice's `choice_id`, Decision 2),
  `location_entered(location_id)` (drives `go_to` — **nothing in the game currently
  emits this**, no LocationArea trigger volumes exist yet; see open-questions.md).
- GameState fields (writer: QuestRunner only): `quest_states` (id -> state),
  `quest_progress` (quest_node id -> `{objective_index, objective_started_day}`,
  not yet part of the section 15 save shape — open question), `quest_timers`
  (Array of `{quest_id, timer_id, start_day}`). Functions: `get_quest_state(id)`
  (default "locked"), `set_quest_state(id, state)` (emits `quest_state_changed`).
- First content authored (Step 13): `web_act1_clearance` with its 3 real nodes
  (`clearance_shortcut_matibag`/`clearance_longcut_clinic`/`clearance_sidedoor_stamps`),
  new minimal locations (`matibag_office_branch`/`tabing_ilog_clinic`/`stamp_clerk_stall`,
  data-only — no scene geometry yet) and NPCs (`rex_matibag`, `clerk_ningning`), plus
  dialogue files for all three talk beats. `clearance_gar_favor` from the design-brief
  example is intentionally omitted this step (Decision 7).

## Required tests
- The barangay-clearance web is completable via any of its three routes, each giving different clues/debts/flags (Step 13 test).
- Web validator flags a goal reachable by only one route type, or with no no-requirement route.
- Quest state transitions (`locked`→`available`→`active`→`done`/`failed`) fire correctly.
- Timer `on_expire` effects apply; side-quest `fail_state` triggers its `followup_quest`.
- `bullying_court` (Step 14): each solution's `requires`/`hidden_until` gating, its effects, the fail path, and the ripple firing once (see below).

## Side quests (Step 14)
- `type: "side_quest"` branches in `QuestRunner` away from node/web logic, same state vocabulary/signals. Gating field is `available_when` (not `requires`) — recheck_all handles the two kinds of quests/webs separately so re-promoting side quests never re-opens a web sibling a prior web completion locked back down.
- A dialogue choice's `choice_id` of the form `"<quest_id>:<solution_id>"` (reusing Step 13's `quest_choice_made` mechanism) picks a solution: `QuestRunner._apply_side_quest_solution` checks `SideQuestLogic.solution_allowed` (its `requires` and, if present, that its `hidden_until` flag is set), runs the solution's `effects`, then marks the side quest `done` unless its `fail_state.when` just became true (-> `failed`, and `start_quest`s `fail_state.followup_quest` if that's a known quest id, else `push_warning`).
- `ripple[]` entries fire once each: `QuestLogic`-sibling `SideQuestLogic.pending_ripples` returns the indices whose `when` now passes and aren't yet in `GameState.side_quest_ripples_fired[id]`.
- `arrival_first_week` (Step 14): a minimal placeholder `quest_node` (no `requires`, one `wait_until: 1 day` objective) that self-activates and completes within the first in-game day with zero player action, so `bullying_court`'s `available_when` (`{"quest": {"id": "arrival_first_week", "state": "done"}}`) is reachable in normal play. Required widening `QuestRunner._check_wait_until_objectives` to also self-start an `available` node whose first objective is `wait_until`.
- First side_quest authored: `bullying_court` (data/quests/bullying_court.json) — giver `jun_jun_pacheco` (via a new gated node in his existing `_intro` dialogue, not a second dialogue file), 4 solutions (one hidden until a flag), a reveal clue, a comedy beat, a fail path, and a ripple. New NPCs `tonyo_bully`/`teacher_maam_rosario` (systems/npc-schedules.md).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 5, 6
- docs/design/UGNAYAN_design_brief.md section 7 (Narrative Web Structure)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 13 (Quest runner and the first web nodes), Prompt 14 (bullying_court side quest)
- .claude/rules/data-json.md
