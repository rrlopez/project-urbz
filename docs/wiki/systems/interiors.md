# Spec card: interiors

## Purpose
Building interiors with no loading screens: seamless cutaway for most buildings, pocket instances with a fast fade only for a few large/complex ones.

## Data files and schema sections
`/data/locations/interiors.json` (world_layout.md section 4.3, verified schema and example below).

```json
{
  "interiors": [
    {
      "id": "sari_sari_store_interior",
      "type": "seamless_cutaway",
      "chunk": "chunk_3_5",
      "building_id": "bldg_sari_sari_store",
      "floors": 2,
      "fade_walls": ["south", "east"],
      "anchors": ["counter", "door", "bench", "stairs_up"]
    },
    {
      "id": "city_hall_interior",
      "type": "pocket_instance",
      "scene": "res://scenes/interiors/city_hall.tscn",
      "entrance": { "chunk": "chunk_5_3", "door_id": "city_hall_main_door" },
      "preload_distance_m": 40,
      "fade_seconds": 0.4,
      "anchors": ["lobby", "permit_counter", "mayor_office_door"]
    }
  ]
}
```

## Rules and numbers
- **Seamless cutaway (~90% of interiors):** player's room, sari-sari store, carinderia, clinic, radio station, copy shop, tricycle terminal office, shops, apartments. Part of the same chunk scene as the exterior (shell + real interior). On entry, roof + camera-facing walls fade out (shader dissolve); upper floors hide when player is on a lower floor. Interior lights/NPCs active only when player is near/inside. Keep interiors small (a few rooms) for performance.
- **Pocket instance (~10%), fast fade:** City Hall, Cathedral, Skybridge Mall, Meridian Tower BPO floors, Hall of Records, Villa Esperanza mansions. Separate scenes, preloaded in background on approach to the door (threaded load). Entry: short fade (~0.3-0.5s) + teleport, no loading screen; if preload isn't ready (rare), a brief animated door/footstep transition instead of a loading bar. Pocket interiors can live in an empty region far outside map bounds or below the world.
- NPC schedules refer to interior anchors the same way as outdoor anchors — one schedule system for both (see systems/npc-schedules.md, systems/locations-anchors.md).
- Decision per building (seamless vs pocket) is made after prototype performance tests (world_layout.md open decision #3).

## Interfaces
- Loader: interior transition handler (TBD name) — reads `/data/locations/interiors.json`, drives fade shader or pocket preload+teleport.
- Uses: `LocationService` for anchor resolution (see systems/locations-anchors.md).
- Functions: TBD.

## Required tests
- Seamless interior: entering fades the correct walls/roof by `fade_walls`; upper floors hide correctly when on a lower floor.
- Pocket interior: preload starts at `preload_distance_m`; entry transition completes in `fade_seconds`; fallback transition plays if preload isn't ready.
- NPC schedules correctly resolve interior anchor positions.

## Source refs
- docs/design/UGNAYAN_world_layout.md sections 4, 4.1, 4.2, 4.3, 9 (open decision #3)
