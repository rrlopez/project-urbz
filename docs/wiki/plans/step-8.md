# Step 8 plan: Locations and anchors

## Goal
Location data (templates s9) for six Tabing-Ilog locations, Marker3D anchors in the test district, a `LocationService` autoload resolving (location_id, anchor) to a navmesh position, and an F1 debug teleport.

## Files
- change `data/locations/tabing_ilog.json`: keep the Step 7 entries (sari_sari_store, poso, basketball_court already present); add barangay_hall, tricycle_terminal, player_room, each with `name_key`, `tags`, `anchors`. Tags/anchors for new ones are placeholders (see Open questions). Drop/keep `scene` on sari_sari_store per OQ; no new `scene` refs to non-existent files.
- change `data/text/en.json`: `loc.*` keys for new locations, `debug.teleport_*` keys.
- create `scripts/world/location_service.gd` (autoload `LocationService`, after DataRegistry/EventBus in project.godot).
- create `scripts/world/location_area.gd` (`class_name LocationArea`, Node3D, `@export var location_id: String`; children are Marker3D named per anchor).
- change `scenes/districts/tabing_ilog_test.tscn`: add NavigationRegion3D (baked NavigationMesh) parenting Ground + Buildings; replace/extend BuildingA-D with six labelled box buildings (StaticBody3D + BoxMesh + Label3D); add `Locations/<id>` LocationArea nodes with Marker3D anchors placed on open ground outside box colliders.
- change `scripts/districts/tabing_ilog_test.gd`: register `Locations` with LocationService on ready; handle teleport signal.
- change `scripts/core/event_bus.gd`: `signal debug_teleport_requested(location_id: String)`.
- change `scripts/ui/debug_panel.gd` + `scenes/ui/debug_panel.tscn`: one button per location ID (built at runtime from LocationService), joined into existing focus chain.
- change `tools/validate_data.py`: per location, `anchors` is a non-empty list of unique snake_case strings; `name_key` exists in en.json.
- optional `data/locations/unlocks.json`: see OQ (not created unless user confirms).

## LocationService API
- `register_areas(root: Node) -> void` — collect LocationArea children; warn if id not in DataRegistry("locations") or anchor names differ from data.
- `has_location(location_id: String) -> bool`
- `get_anchor_names(location_id: String) -> PackedStringArray` — from DataRegistry entry.
- `get_anchor_position(location_id: String, anchor: String = "") -> Vector3` — Marker3D global_position snapped via `NavigationServer3D.map_get_closest_point(world_3d.navigation_map, pos)`; empty anchor = first in data list; unknown id/anchor returns `Vector3.INF` + push_warning.
- `get_location_ids() -> PackedStringArray` — only entries with an `anchors` key (DataRegistry may also store the district file itself under "locations").
- `is_district_unlocked(district_id: String) -> bool` — `start_unlocked` true, or any `unlocks.json` route `when` passes ConditionEvaluator. Only if OQ-4 approved.

## Debug teleport
Reuse the F1 `debug_panel_toggle` panel (no new InputMap action). Button -> `EventBus.debug_teleport_requested(id)` -> district script sets `player.global_position = LocationService.get_anchor_position(id)` and zeroes velocity. Debug builds only, like existing panel.

## Ordered tasks
1. Extend tabing_ilog.json + en.json; extend validator; run `python3 tools/validate_data.py`.
2. LocationArea script; LocationService autoload + project.godot entry.
3. Scene: six labelled boxes, LocationArea + Marker3D anchors, NavigationRegion3D bake.
4. EventBus signal, debug panel buttons, district teleport handler.
5. Tests; `bash tools/check_all.sh`.

## Tests (GUT)
- `test_location_service.gd`: all six ids present; anchor names match data; unknown id/anchor -> INF + no crash; registered markers resolve to their positions (headless fixture scene).
- `test_location_anchors_walkable.gd`: load tabing_ilog_test, await nav map sync, for each id/anchor: resolved point within 0.1 m of Marker3D (xz) and a downward raycast hits Ground (walkable), not a building.
- `test_debug_teleport.gd`: emit signal for each id; player position equals resolved anchor.
- validator test: missing/duplicate anchors produce a readable error.

## Godot APIs to verify (verify-api)
NavigationRegion3D.bake_navigation_mesh(on_thread), NavigationMesh source geometry settings (parsed static colliders), NavigationServer3D.map_get_closest_point, map_get_iteration_id / map_changed for first-frame sync, World3D.navigation_map, Label3D billboard, PhysicsDirectSpaceState3D.intersect_ray + PhysicsRayQueryParameters3D.create.

## Risks
- Nav map is empty until first sync; closest-point returns origin. Must await sync in service callers and tests.
- Baking in editor vs runtime; headless GUT may need runtime bake.
- Existing interactables (Fridge/Bed/Shower/Tv/WaterPumpPoso) may overlap new boxes; reposition minimally, do not change their data.

## Open questions (added to open-questions.md)
1. District layout/scale: placement and size of the six boxes and anchor positions are unspecified; placeholder grid around the existing poso area.
2. Anchor names and tags for barangay_hall, tricycle_terminal, player_room are unspecified; placeholders proposed (e.g. `door`, `desk`; `queue`, `bay`; `bed`, `door`).
3. sari_sari_store `scene` points to non-existent store.tscn; keep as future pocket interior ref (validator must not require file), or remove?
4. unlocks.json: no Tabing-Ilog routes defined (start_unlocked). Implement `is_district_unlocked` now with a test fixture (spec card lists the test), or defer?
5. player_room is an interior (systems/interiors.md); this step builds it as an outdoor box area only.
