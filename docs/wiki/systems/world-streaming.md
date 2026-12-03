# Spec card: world-streaming

## Purpose
One continuous open world, no loading screens between districts, within a performance budget — chunk-based streaming driven entirely by data, so adding content never needs new code.

## Data files and schema sections
Chunk/district layout is scene + data (chunk scenes + `city_state` thresholds for visual variants, see systems/city-state.md, batch 7). No data-templates dependency for the core streaming mechanics — fully specified in world_layout.md.

## Rules and numbers
- Design principles: dense not huge (something every ~30s of walking); one continuous world (fast-travel jeepney is convenience, not a loading mask); fixed 2.5D ortho camera shows ~60-90 m across; everything data-driven.
- Map: ~1.0 km² playable land, ~2,400 x 2,000 m bounding box incl. bay. 8 districts with footprints (e.g. Tabing-Ilog 450x350 m, Bagong Look 500x300 m — see world_layout.md section 2 table for all). End-to-end traversal (Kampus Row to Bagong Look) ≈6-10 min on foot at walk 3.5 / run 6 m/s.
- Chunk grid: 128m x 128m chunks (tunable — open decision #1), scene path `res://scenes/world/chunks/chunk_<x>_<z>.tscn`. ~60 land chunks for the full map.
- `WorldStreamer` autoload tracks player chunk + load radius: radius 1 (3x3) fully loaded (geometry, props, nav, NPCs); radius 2 (5x5 ring) low-detail (distant LOD only); beyond: unloaded.
- Loading: `ResourceLoader.load_threaded_request()`/`load_threaded_get()`, instance over several frames (a few ms/frame budget); prefetch ahead of player velocity/facing; unload with hysteresis delay to avoid border-thrash; always-loaded low-poly skyline layer.
- LOD/culling: mesh LOD + `visibility_range`; occlusion culling in dense areas; `MultiMeshInstance3D` for repeated props; merged static meshes + atlased textures per district; baked lighting/lightmaps; target 60 FPS mid-range PC, lower budget for web demo.
- Navigation: one navmesh region per chunk with edge connections; off-radius NPCs use "expected location by time" and spawn physically on chunk load (see systems/npc-schedules.md).
- World state is never stored in chunk scenes: visual variants come from `city_state` thresholds on load and update live; persistent object state (doors, items, murals) saved by stable object ID — every placeable/collectible needs a stable unique ID, never an auto-generated node name.
- Web build: vertical slice only (one district); full open world targets desktop; compile-time web-light flag (lower textures, smaller load radius).
- Build order (world_layout.md section 8): chunk-streaming prototype → cross-chunk navmesh → seamless interior → pocket interior → skyline/LOD → district visual variants → collectible framework → first mini-activity → performance pass.
- Debug tools to build early: chunk overlay, teleport to any chunk/location ID, forced load radius, memory/frame graphs, "show all collectibles" toggle.

## Interfaces
- Autoload: `WorldStreamer` (TBD — not yet created).
- Uses: `city_state` (systems/city-state.md), `LocationService` (systems/locations-anchors.md).
- Functions: TBD.

## Required tests
- Player crosses chunk borders seamlessly at run speed, no hitch.
- NPC pathing works across chunk-border navmesh edge connections.
- Load/unload hysteresis prevents thrashing when walking back and forth at a border.
- Debug chunk-overlay and teleport tools work.

## Source refs
- docs/design/UGNAYAN_world_layout.md sections 1-3, 8, 9
