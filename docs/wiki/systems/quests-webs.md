# Spec card: quests-webs

## Purpose
Narrative graph structure (hubs + node webs, not a line) with the equal-weight rule, so every goal has multiple viable routes and each route delivers a clue, suspense and a laugh.

## Data files and schema sections
Quest node/web/side-quest schema at data-templates sections 5 and 6 — OPEN: file missing (see open-questions.md). Concrete node example verified in design brief section 7 (reproduced below).

```json
{
  "id": "clearance_shortcut_matibag",
  "type": "quest_node",
  "district": "tabing_ilog",
  "requires": { "flags": ["met_kapitan_gar"], "min_influence": 1 },
  "gives": { "influence": 2, "debts": [{"to": "matibag", "size": "medium"}] },
  "clue": "name_on_list",
  "suspense": "followed_after_visit",
  "comedy": "stamp_pad_runs_dry",
  "unlocks": ["barangay_clearance", "node_followup_list"]
}
```

## Rules and numbers
- Story is a graph of nodes (scene/quest/discovery), not a straight line (design brief 7).
- Hubs are big set pieces everyone passes through (Barangay Meeting, Fiesta, Landfall). Between hubs: a web of about 5-8 nodes with several entrances.
- Route types: **Shortcut** (faster, riskier, leaves a debt/secret), **Longcut** (slower, gains relationships/clues), **Side door** (odd, often comedic, reveals a clue).
- **Equal-weight rule:** every route delivers one mystery clue, one suspense beat, one laugh. Shortcuts swap content, not skip it (more tension/fewer clues vs. more discovery/less tension). Mirrored in `.claude/rules/narrative-writing.md`.
- Every mystery has 2+ clue types (document, person, object, rumor) so it's solvable through different exploration.
- `.claude/rules/data-json.md` requirement: every goal needs 2+ routes using different skills/stats, plus one no-requirement route; every check has fail_forward (ties to systems/condition-effect-engine.md).
- Quest states (prompt sequence Step 13): locked, available, active, done, failed.
- Objective types: go_to, talk_to, have_item, choice, use_object, wait_until.
- Timers (ticking clocks) with `on_expire` effects.
- Web validation must warn if a goal can only be reached by one route type.
- First web to author (Step 13): "Get a barangay clearance" — 3 nodes (shortcut via Atty. Matibag's office, longcut via clinic favors, side door via a stamp clerk), each with one clue, one suspense beat, one comic beat.

## Interfaces
- Quest runner (TBD — not yet created).
- Quest log UI: separate tab or inside the Kuwaderno (see systems/kuwaderno.md).
- Uses: `ConditionEvaluator`/`EffectRunner` for `requires`/`gives`.
- Functions: TBD.

## Required tests
- The barangay-clearance web is completable via any of its three routes, each giving different clues/debts/flags (Step 13 test).
- Web validator flags a goal reachable by only one route type.
- Quest state transitions (locked→available→active→done/failed) fire correctly.
- Timer `on_expire` effects apply.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 7 (Narrative Web Structure)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 13 (Quest runner and the first web nodes)
- .claude/rules/data-json.md
- docs/design/UGNAYAN_data_templates.md sections 5, 6 — MISSING, see open-questions.md
