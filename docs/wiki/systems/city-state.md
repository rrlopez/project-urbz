# Spec card: city-state

## Purpose
Six city-wide variables that must be visible in the world (not just numbers in a menu) — the city reacting physically to the player's choices and the story's progress.

## Data files and schema sections
`/data/city_state.json`, schema at data-templates section 12 — OPEN: file missing (see open-questions.md).

## Rules and numbers
- Six variables (design brief 6.4): housing security, flood readiness, corruption level, community cohesion, economic health, information climate.
- Visible-change examples: cleaner streets, new towers, demolition notices, murals, closed stalls, repaired drainage.
- `city_delta` effect changes variables (prompt sequence Step 16) — part of the shared effect language (see systems/condition-effect-engine.md).
- Visual thresholds swap scene variants on chunk load: clogged vs cleared drains, orange marks spreading on houses, murals and festival lights, crowd density changes (see systems/world-streaming.md section 3.5 — variants selected from `city_state` thresholds, never stored in chunk scenes).
- A city status panel (Kuwaderno or HUD) shows all six variables.
- Known consumers: jobs' `economic_health` gates hours/stalls/job availability (see systems/jobs.md); culture-refs' politician-name satire density scales with `corruption_level` (see systems/culture-refs.md).

## Interfaces
- GameState: `city_state` dict of the six variables (TBD exact keys/ranges, OPEN pending data templates).
- Effect: `city_delta` (TBD implementation).
- UI: city status panel (TBD scene).
- Functions: TBD.

## Required tests
- Debug command changes a variable and the world visibly changes (threshold-based scene variant swap) — Step 16 test.
- City status panel reflects live variable values.
- `city_delta` effect correctly updates GameState.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.4
- docs/design/UGNAYAN_prompt_sequence.md Prompt 16 (City state and visible world change)
- docs/design/UGNAYAN_world_layout.md section 3.5
- docs/design/UGNAYAN_data_templates.md section 12 — MISSING, see open-questions.md
