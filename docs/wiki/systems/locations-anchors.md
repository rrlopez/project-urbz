# Spec card: locations-anchors

## Purpose
Location data and named anchor points so any system (schedules, quests, debug teleport) can resolve a location + anchor ID to a world position. Works the same outdoors and indoors (see systems/interiors.md for interior-specific pocket/seamless rules).

## Data files and schema sections
Location schema at `docs/design/UGNAYAN_data_templates.md` section 9 — OPEN: file missing (see open-questions.md). Interiors concretely shown in `/data/locations/interiors.json` (world layout 4.3, example below) — exterior/location file path and exact fields otherwise OPEN.

Example interior entry (world_layout.md 4.3, verified text):
```json
{
  "id": "sari_sari_store_interior",
  "type": "seamless_cutaway",
  "chunk": "chunk_3_5",
  "building_id": "bldg_sari_sari_store",
  "floors": 2,
  "fade_walls": ["south", "east"],
  "anchors": ["counter", "door", "bench", "stairs_up"]
}
```

## Rules and numbers
- Each location: an ID, a scene/area in the district, named anchor points (Marker3D) (prompt sequence Step 8).
- `LocationService`: given a location ID + anchor name, returns a world position on the navmesh.
- Tabing-Ilog test district locations (Step 8): `sari_sari_store`, `poso`, `basketball_court`, `barangay_hall`, `tricycle_terminal`, `player_room`. Placeholder box buildings with labels.
- NPC schedules refer to interior anchors the same way as outdoor anchors — one schedule system for both (world_layout 4.3).
- Debug: teleport to any location ID; anchors must land on walkable ground (Step 8 test).

## Interfaces
- Service: `LocationService` (TBD — not yet created). Function: resolve(location_id, anchor_name) -> world position. Exact signature TBD.
- Debug command: teleport-to-location (TBD name).

## Required tests
- Debug teleport to each Tabing-Ilog location ID lands the player on walkable ground at the named anchor.
- LocationService returns correct positions for all six Tabing-Ilog locations.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 8 (Locations and anchors)
- docs/design/UGNAYAN_world_layout.md section 4.3 (interiors data example)
- docs/design/UGNAYAN_data_templates.md section 9 — MISSING, see open-questions.md
