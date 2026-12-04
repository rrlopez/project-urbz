# Spec card: locations-anchors

## Purpose
Location data and named anchor points so any system (schedules, quests, debug teleport) can resolve a location + anchor ID to a world position. Works the same outdoors and indoors (see systems/interiors.md for interior-specific pocket/seamless rules).

## Data files and schema sections
`/data/locations/<district>.json`, schema at data-templates section 9:
```json
{
  "district": "tabing_ilog",
  "unlock": { "start_unlocked": true },
  "locations": [
    { "id": "sari_sari_store", "name_key": "loc.sari_sari_store",
      "scene": "scenes/districts/tabing_ilog/store.tscn",
      "tags": ["shop", "social_hub"], "anchors": ["counter", "door", "bench"] },
    { "id": "poso", "name_key": "loc.poso", "tags": ["water", "gossip"], "anchors": ["queue_start", "pump"] }
  ]
}
```
District unlock routes, `/data/locations/unlocks.json` (section 9): per district, a `routes` array of `{ id, when: <condition> }`, e.g. `trust_route` on a quest-done condition, `influence_route` on `influence_gte`.
Interior entry example (world_layout 4.3, verified): `/data/locations/interiors.json` — `{ id, type, chunk, building_id, floors, fade_walls, anchors }`.

## Rules and numbers
- Each location: an ID, a scene/area in the district, named anchor points (Marker3D) (prompt sequence Step 8, section 9).
- `LocationService`: given a location ID + anchor name, returns a world position on the navmesh.
- Tabing-Ilog test district locations (Step 8): `sari_sari_store`, `poso`, `basketball_court`, `barangay_hall`, `tricycle_terminal`, `player_room`. Placeholder box buildings with labels.
- NPC schedules refer to interior anchors the same way as outdoor anchors — one schedule system for both (world_layout 4.3).
- Debug: teleport to any location ID; anchors must land on walkable ground (Step 8 test).

## Interfaces
- Autoload `LocationService` (scripts/world/location_service.gd, registered after DataRegistry/EventBus): `register_areas(root)`, `has_location(id)`, `get_location_ids()`, `get_anchor_names(id)`, `get_anchor_position(id, anchor="") -> Vector3` (navmesh-snapped via `NavigationServer3D.map_get_closest_point`; returns `Vector3.INF` + `push_warning` for an unknown id/anchor; empty anchor = first listed).
- `LocationArea` (scripts/world/location_area.gd): scene node class with a `location_id` export, placed under a `Locations/` node per district scene, with `Marker3D` children per anchor.
- Debug: F1 debug panel (`debug_panel_toggle`) has one teleport button per location; pressing it emits `EventBus.debug_teleport_requested(location_id)`, which the district script (e.g. scripts/districts/tabing_ilog_test.gd) handles by moving the player to that location's anchor.
- District scene requirement: a baked `NavigationRegion3D` must exist and be synced (empirically ~20 frames after baking) before `get_anchor_position` returns a real value — documented risk, not yet made robust against earlier calls.
- District-unlock logic (`unlocks.json`, `is_district_unlocked`) is not built — deferred, open question.
- Autoload `FastTravel` (scripts/world/fast_travel.gd, Step 17, registered after GameState/EffectRunner): once a `services[]` entry on
  some NPC's data (e.g. `data/npcs/jeepney_barker_manong_ben.json`'s `jeepney_fast_travel`) is unlocked (`GameState.unlocked_services`,
  via the `unlock_service` effect), `travel(stop_id)` emits `EventBus.fast_travel_requested(stop_id)` — handled by a district script the
  same way it already handles `debug_teleport_requested` (moves the player to `LocationService.get_anchor_position(stop_id)`). Travel is
  free for now (no pesos cost gating). Step 17's fast-travel stops reuse 3 existing Tabing-Ilog placeholders: `tricycle_terminal`,
  `sari_sari_store`, `poso` — see systems/rumors.md.

## Required tests
- Debug teleport to each Tabing-Ilog location ID lands the player on walkable ground at the named anchor.
- LocationService returns correct positions for all six Tabing-Ilog locations.
- A district unlock route (`routes` condition) correctly gates access.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 9 (locations file, unlocks.json)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 8 (Locations and anchors)
- docs/design/UGNAYAN_world_layout.md section 4.3 (interiors data example)
