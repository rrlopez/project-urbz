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
- Quest runner (TBD — not yet created).
- Quest log UI: separate tab or inside the Kuwaderno (see systems/kuwaderno.md).
- Uses: `ConditionEvaluator`/`EffectRunner` for `requires`/`on_complete`.
- Functions: TBD.

## Required tests
- The barangay-clearance web is completable via any of its three routes, each giving different clues/debts/flags (Step 13 test).
- Web validator flags a goal reachable by only one route type, or with no no-requirement route.
- Quest state transitions (`locked`→`available`→`active`→`done`/`failed`) fire correctly.
- Timer `on_expire` effects apply; side-quest `fail_state` triggers its `followup_quest`.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 5, 6
- docs/design/UGNAYAN_design_brief.md section 7 (Narrative Web Structure)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 13 (Quest runner and the first web nodes)
- .claude/rules/data-json.md
