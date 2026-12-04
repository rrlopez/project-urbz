# Step 16 plan: City state and visible world change
Goal: seed six city vars from data/city_state.json, clamp 0-100, swap placeholder scene variants in tabing_ilog_test from `visual_thresholds`, show a city HUD, debug-drive it.
Cards: systems/city-state.md, condition-effect-engine.md, world-streaming.md (chunks unbuilt; out of scope). Schema: data-templates section 12 (city_state.json only; factions stay `GameState.FACTION_IDS`).

## Files
- data/city_state.json (new): `{ "vars": {6 start values per section 12}, "visual_thresholds": [4 card examples] }`.
- scripts/core/game_state.gd (change): clamp in `set_city`; `seed_city_from_data()`; call it from `_ready` and `reset()`.
- scripts/world/city_visuals.gd (new, autoload `CityVisuals`): computes active world_states, emits change signal. Holds no scene refs.
- scripts/world/city_variant_node.gd (new, `class_name CityVariantNode`, Node3D): `@export var world_state: String`, `@export var show_when_active: bool = true`; sets `visible` on signal + at `_ready`.
- scenes/districts/tabing_ilog_test.tscn (change): new `CityVariants` Node3D with placeholder primitive meshes (see below); add `CityStatusHud`.
- scripts/ui/city_status_hud.gd + scenes/ui/city_status_hud.tscn (new): display-only CanvasLayer, copies reputation_hud pattern.
- scripts/ui/debug_panel.gd + its .tscn, data/debug/city_demos.json (new), data/text/en.json, tools/validate_data.py, project.godot (autoload), tests (below).

## Interfaces
- `GameState.set_city(var_id, value)`: stores `clampf(value, 0.0, 100.0)`, emits `city_var_changed` with clamped value; skip emit if unchanged. EffectRunner `city_delta` gets clamping for free (no change there).
- `GameState.seed_city_from_data() -> void`: `city = vars.duplicate()` from `DataRegistry.get_entry("city_state","city_state")`; no emits (missing file -> push_warning, city = {}).
- `CityVisuals.is_active(world_state: String) -> bool`; `CityVisuals.active_world_states() -> Array[String]`; `CityVisuals.recompute() -> void` (connected to `city_var_changed`, run once at `_ready` after seeding).
- Pure helper `static func evaluate_thresholds(city: Dictionary, thresholds: Array) -> Dictionary` (world_state -> bool) in city_visuals.gd, for unit tests. A world_state is active if ANY entry naming it is true; `gte`/`lte` inclusive.
- EventBus: new `city_world_state_changed(world_state: String, active: bool)`, emitted only on transitions. Chosen over per-scene recompute so threshold logic lives in one place and future chunk loads can query `is_active`.

## Scene variants (tabing_ilog_test, under `CityVariants`)
- `DrainsClogged` (world_state `drains_clogged_visible`), `DrainsCleared` (`drains_cleared_new_pumps`); a neutral `DrainsNormal` shown when neither active is NOT added (no data for it; open question).
- `OrangeMarks` (`orange_marks_spreading`): orange box decals on Buildings.
- `MuralsFestivalLights` (`murals_and_festival_lights`): mural quads + small emissive spheres.
- Crowd density: no threshold in section 12 examples. Plan adds `CrowdExtras` (placeholder capsule meshes) bound to `murals_and_festival_lights` ONLY if user approves; else deferred (open question). Not touching NpcDirector.
All placeholders are primitive meshes (no external assets, nothing for ASSETS.md).

## HUD
CityStatusHud: top-right below ReputationHud, six Labels `"<name>: <int>"`, names from en.json keys `city_var_<id>`; updates on `city_var_changed`, initial read at `_ready`; not focusable. Chosen over a Kuwaderno tab: card lists Kuwaderno as debts/clues/promises/people; HUD is lower risk.

## Debug panel (F1)
5 buttons, values in data/debug/city_demos.json `[{id, text_key, var, value}]` (no hardcoded numbers): `flood_clogged` (flood_readiness 15), `flood_cleared` (65), `cohesion_murals` (community_cohesion 75), `housing_orange` (housing_security 20), plus `city_reset` (re-seed + emit per var). Rationale: one-click threshold crossings make the Step 16 test obvious; `city_delta` path covered by tests.

## validate_data.py
Add `validate_city_state`: `vars` has exactly the six ids, numbers 0-100; each threshold has `var` in vars, exactly one of `gte`/`lte` numeric 0-100, snake_case `world_state`. Validate city_demos.json: var known, value 0-100, text_key exists.

## Ordered tasks
1. city_state.json + validator; run validate_data.py.  2. GameState clamp + seed; tests.  3. EventBus signal + CityVisuals autoload; tests.  4. CityVariantNode + scene nodes.  5. HUD.  6. Debug buttons + en.json.  7. `bash tools/check_all.sh`.

## Tests
- tests/unit/test_city_state.gd: seeding values, set_city clamps (-5 -> 0, 130 -> 100), city_delta via EffectRunner clamps, `city` condition after seeding.
- tests/unit/test_city_visuals.gd: evaluate_thresholds boundaries (20 inclusive, 21 off), transition-only emits, OR across entries.
- tests/unit/test_city_status_hud.gd: labels reflect live values (pattern: test_reputation_hud.gd).
- tests/unit/test_city_variant_node.gd: visibility toggles on signal.

## Godot APIs to verify
`clampf`, `@export` on String/bool in Node3D, autoload order (CityVisuals after GameState/DataRegistry) in project.godot.

## Risks / open questions (add to open-questions.md)
- Generic chunk-based variant swapping (world-streaming 3.5) is future work; this step is single-scene only.
- Crowd-density threshold and its world_state are not in section 12; need user decision.
- Neutral "between thresholds" visuals (e.g. normal drains for 21-59) unspecified.
- Overlapping/contradicting world_states (e.g. if both drain states active via other entries) unspecified.
- Save/load of `city` deferred to Step 19.
