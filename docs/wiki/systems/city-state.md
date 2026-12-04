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
- Data: `/data/city_state/city_state.json` (`id: "city_state"`, type key `"city_state"` in DataRegistry — the file lives in its own subfolder so DataRegistry's first-path-segment typing doesn't key it as `"city_state.json"`), `vars` dict of the six keys above plus `visual_thresholds` (the four worked examples).
- GameState: `city: Dictionary`; `set_city(var_id, value)` now clamps to `[0, 100]` via `clampf` and only emits `city_var_changed` when the clamped value actually changes; `get_city(var_id) -> float`; new `seed_city_from_data() -> void` copies `vars` from the data file into `city` (called from `_ready()` and `reset()`, so a fresh game starts at the designed baseline instead of all-zero).
- Effect: `city_delta` (`{ var, amount }`, EffectRunner, unchanged — gets clamping for free through `set_city`).
- Autoload `CityVisuals` (scripts/world/city_visuals.gd): recomputes which `visual_thresholds` entries are true whenever `EventBus.city_var_changed` fires (and once at startup after seeding); `is_active(world_state: String) -> bool`, `active_world_states() -> Array[String]`; static `evaluate_thresholds(city: Dictionary, thresholds: Array) -> Dictionary` (world_state -> bool, OR'd across entries naming the same world_state, `gte`/`lte` inclusive) for pure unit testing. Emits new EventBus signal `city_world_state_changed(world_state: String, active: bool)` only on a transition.
- `CityVariantNode` (scripts/world/city_variant_node.gd, `class_name CityVariantNode`, Node3D): `@export var world_state: String`, `@export var show_when_active: bool = true`; sets its own `visible` at `_ready()` and on `city_world_state_changed`. Used in `scenes/districts/tabing_ilog_test.tscn` under a `CityVariants` node for four placeholder primitive-mesh variants: `DrainsClogged`/`DrainsCleared` (flood_readiness thresholds), `OrangeMarks` (housing_security), `MuralsFestivalLights` (community_cohesion).
- UI: `scripts/ui/city_status_hud.gd` + `scenes/ui/city_status_hud.tscn` (`CityStatusHud`), a display-only CanvasLayer below `ReputationHud` showing all six variables as `"<name>: <int>"` labels (names from `city_var_<id>` text keys), updated on `city_var_changed`.
- Debug: F1 debug panel gained 5 buttons driven by `data/debug/city_demos.json` (`demos[]`: `{id, text_key, var, value}`) — four jump a named variable straight across one of its thresholds, one resets `city` to the seeded baseline (force-re-emitting `city_var_changed` per var so the HUD/variants refresh even though the values may be unchanged from a prior demo).
- `tools/validate_data.py`: `validate_city_state` (exactly the six ids, each 0-100; each threshold names a known var, exactly one of `gte`/`lte` 0-100, snake_case `world_state`) and `validate_city_demos` (unique ids, known var, value 0-100, resolving `text_key`).

## Required tests
- Debug command changes a variable and the world visibly changes (threshold-based scene variant swap, e.g. `flood_readiness` crossing 20 or 60) — Step 16 test. Covered by `test_city_variant_node.gd` + the debug-panel buttons.
- City status panel reflects live variable values (`test_city_status_hud.gd`).
- `city_delta` effect correctly updates GameState and clamps to 0-100 (`test_city_state.gd`, `test_effect_runner.gd`).
- `CityVisuals.evaluate_thresholds` boundary cases (inclusive gte/lte, OR across entries) and transition-only signal emission (`test_city_visuals.gd`).

## Source refs
- docs/design/UGNAYAN_data_templates.md section 12 (factions.json, city_state.json)
- docs/design/UGNAYAN_design_brief.md section 6.4
- docs/design/UGNAYAN_prompt_sequence.md Prompt 16 (City state and visible world change)
- docs/design/UGNAYAN_world_layout.md section 3.5
