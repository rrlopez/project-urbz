# Spec card: city-state

## Purpose
Six city-wide variables that must be visible in the world (not just numbers in a menu) — the city reacting physically to the player's choices and the story's progress.

## Data files and schema sections
`/data/factions.json`, schema at data-templates section 12: `factions` array, each `{ id, name_key, start: 0 }` — `residents`, `machine`, `business`, `media`, `civil_society`.
`/data/city_state.json`, schema at section 12: `vars` dict (0-100), starting values: `housing_security: 55`, `flood_readiness: 30`, `corruption_level: 70`, `community_cohesion: 50`, `economic_health: 45`, `information_climate: 40`. `visual_thresholds` array of `{ var, gte|lte, world_state }`, worked examples: `flood_readiness <= 20` → `drains_clogged_visible`; `flood_readiness >= 60` → `drains_cleared_new_pumps`; `community_cohesion >= 70` → `murals_and_festival_lights`; `housing_security <= 25` → `orange_marks_spreading`.

## Rules and numbers
- Six variables (design brief 6.4): housing security, flood readiness, corruption level, community cohesion, economic health, information climate; range 0-100 (section 12).
- Visible-change examples: cleaner streets, new towers, demolition notices, murals, closed stalls, repaired drainage.
- `city_delta` effect changes variables (section 2; prompt sequence Step 16) — part of the shared effect language (see systems/condition-effect-engine.md).
- Each `visual_thresholds` entry swaps a scene variant on chunk load (see systems/world-streaming.md section 3.5 — variants selected from `city_state` thresholds, never stored in chunk scenes).
- A city status panel (Kuwaderno or HUD) shows all six variables.
- Known consumers: jobs' `economic_health` gates hours/stalls/job availability (see systems/jobs.md); culture-refs' politician-name satire density scales with `corruption_level` (see systems/culture-refs.md).

## Interfaces
- GameState: `city_state.vars` dict of the six keys above, each 0-100.
- Effect: `city_delta` (`{ var, amount }`, TBD implementation).
- UI: city status panel (TBD scene).
- Functions: TBD.

## Required tests
- Debug command changes a variable and the world visibly changes (threshold-based scene variant swap, e.g. `flood_readiness` crossing 20 or 60) — Step 16 test.
- City status panel reflects live variable values.
- `city_delta` effect correctly updates GameState and clamps to 0-100.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 12 (factions.json, city_state.json)
- docs/design/UGNAYAN_design_brief.md section 6.4
- docs/design/UGNAYAN_prompt_sequence.md Prompt 16 (City state and visible world change)
- docs/design/UGNAYAN_world_layout.md section 3.5
