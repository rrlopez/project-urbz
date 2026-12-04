# Spec card: scripted-events

## Purpose
One-time world events ("hubs") that gather specific NPCs at a place/time and resolve
into one of several outcomes based on player state, driving flags, dialogue, NPC
positions and city variables afterward. First instance: `barangay_meeting` (Act 1
climax, design brief section 5/7).

## Data files and schema sections
`/data/events/<id>.json`, schema at data-templates section 13:
```json
{
  "id": "barangay_meeting",
  "type": "scripted_event",
  "trigger": { "all": [ { "quest": { "id": "web_act1_clearance", "state": "done" } }, { "day_type": "weekday" } ] },
  "location": "basketball_court",
  "time": "19:00",
  "participants": ["kapitan_gar", "ka_dencio", "vergara_rep", "lola_pacing"],
  "player_options_depend_on": ["trust", "influence", "faction.residents", "clues_collected"],
  "outcomes": [
    { "id": "community_resists", "when": { "trust_gte": 20 }, "effects": [ { "set_flag": "act2_path_resistance" } ] },
    { "id": "deal_brokered", "when": { "influence_gte": 20 }, "effects": [ { "set_flag": "act2_path_deal" } ] },
    { "id": "chaos", "when": {}, "effects": [ { "set_flag": "act2_path_chaos" } ] }
  ]
}
```
Uses the shared condition language (section 1: `quest`, `day_type`, `trust_gte`,
`influence_gte`, `faction`, `clue`) and effect language (section 2: `set_flag`,
`play_event`, plus any of `add_trust`/`faction_delta`/`city_delta`/`set_npc_state`/
`move_npc_home`/`start_rumor`/etc. for outcome consequences).

## Rules and numbers
- `trigger` is evaluated like any other condition; once true, the event fires at
  `location`/`time` (first matching day).
- `outcomes` are checked top-to-bottom; first whose `when` passes wins. An empty
  `when: {}` always passes, so the last outcome is the catch-all default (`chaos`).
- Only one outcome fires per event instance; its `effects` run once.
- `player_options_depend_on` lists which player state the in-scene dialogue choices
  should branch on (`trust`, `influence`, `faction.<id>`, `clues_collected`) — it
  documents intent for dialogue authoring, it is not itself machine-evaluated.
  OPEN: whether `clues_collected` means a specific `clue` id or a count; no count
  condition key exists in section 1. See open-questions.md.
- Narrative requirement (`.claude/rules/narrative-writing.md`): dialogue must be
  funny and tense; each of the 3 outcomes needs visible consequences (NPC
  positions, dialogue, city variables), per Prompt 18's test.
- `vergara_rep` is a new NPC (Vergara Land community-relations rep, glossary.md) —
  not yet authored. Design brief 10A/narrative-writing guardrails apply.

## Interfaces
Implemented Step 18 (docs/wiki/plans/step-18.md), following the
`world_rules.json`/`NpcLifecycle` precedent (systems/npc-lifecycle.md):
- `scripts/events/event_logic.gd` (`EventLogic`, pure static, no autoload
  access): `trigger_passes(event, matcher)`, `is_convene_time(event,
  total_minutes)` (HH:MM == clock minute-of-day, reuses
  `ScheduleResolver.parse_hhmm`), `pick_outcome(outcomes, matcher)` (first
  `when` that passes top-to-bottom; `{}` always passes).
- Autoload `EventRunner` (`scripts/events/event_runner.gd`, registered after
  QuestRunner/NpcLifecycle in `project.godot`): on every `EventBus.minute_changed`,
  checks each loaded `events/*` entry not yet in `GameState.events_fired`;
  once `trigger_passes` and `is_convene_time` both hold, calls `play_event`.
  `play_event(event_id)`: marks the event fired, emits
  `EventBus.scripted_event_started`, force-activates each participant's own
  `"<event_id>_convene"` `schedule_overrides` entry via EffectRunner's
  `add_schedule_override`, then starts a dialogue with the *same id as the
  event* (`DialogueRunner.start(event_id)` — no separate `dialogue` field).
  On that dialogue's `EventBus.dialogue_ended`, picks the first matching
  outcome (`EventLogic.pick_outcome`), runs its `effects`, sets a shared
  `"<event_id>_done"` flag, and emits `EventBus.scripted_event_resolved(id,
  outcome_id)`. `EventBus.day_changed` is also connected but is an
  intentional no-op — `minute_changed` alone already re-checks every event
  every day.
- `EventBus.play_event_requested(id)`: EffectRunner's `play_event` effect
  (moved out of `STUBBED_KEYS`) just emits this signal; `EventRunner` listens
  and calls its own `play_event`, avoiding a direct EffectRunner->EventRunner
  reference (same pattern as `start_rumor`/other cross-system effects).
- `GameState.events_fired: Array[String]` (reset in `reset()`): once-only
  re-fire guard, appended on **start** (not resolve) so an abandoned scene
  cannot replay — not yet part of the data_templates.md section 15 save
  shape (see docs/wiki/systems/save-load.md).
- Dialogue `data/dialogue/barangay_meeting.json` (systems/dialogue.md): an
  opening "continue" node, then a `choices` node with 4 gated choices
  (`trust_gte 20`/`influence_gte 20`/`faction.residents gte`/`any` of the
  3 clearance clue ids) plus 1 always-visible ungated choice; choices only
  nudge player state (e.g. `faction_delta`), never hardcode an outcome —
  `pick_outcome` alone decides it from whatever trust/influence/faction/clue
  state exists once the dialogue ends.
- Validator schema for `/data/events/*.json` in both `tools/validate_data.py`
  (`validate_event`) and `scripts/core/data_validator.gd`
  (`DataValidator._validate_events`): `type == "scripted_event"`, `location`
  resolves, `time` is HH:MM, `participants` non-empty and resolve,
  `outcomes` non-empty with known `effects[]` and a last entry whose `when`
  is empty (the catch-all default), and `trigger`'s `check`s carry
  `fail_forward`.
- Known gap: `add_schedule_override` has no "un-force" effect, so a
  participant's `"<event_id>_convene"` override (once force-activated) stays
  active on every future matching day, not just the evening the event fires.
  Harmless for a one-time Act 1 climax but flagged in
  docs/wiki/open-questions.md for whichever later step needs a real
  un-force/expire mechanism.

## Required tests
- Trigger condition gates correctly (does not fire before `quest.web_act1_clearance`
  is done, or on the wrong day_type).
- Each outcome's `when` is checked in order; `chaos` is the fallback when neither
  trust nor influence threshold is met.
- Each outcome's effects run exactly once; the event does not re-fire after.
- Post-event world changes are visible: NPC schedule/position change, a new
  dialogue branch, and a city variable shift differ per outcome.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 13 (Events and Global Rules)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 18 (The Barangay Meeting)
- docs/design/UGNAYAN_design_brief.md sections 5, 7 (Act 1 climax, hubs)
- docs/wiki/systems/npc-lifecycle.md (world_rules precedent), quests-webs.md
  (web_act1_clearance, hub_out: hub_barangay_meeting)
