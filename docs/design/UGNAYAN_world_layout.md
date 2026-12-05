# UGNAYAN: World Layout, Streaming and Collectibles Spec

> Companion to `UGNAYAN_design_brief.md` and `UGNAYAN_data_templates.md`. This file defines the **size and layout of Santa Luningning**, how the open world streams in Godot with **no loading screens between areas**, how interiors work, and how collectibles and extra content plug into the data system. Treat the numbers as a first draft to tune during prototyping.

---

## 1. Design Principles

1. **Dense, not huge.** A compact map packed with things to do beats a large empty one. Every 30 seconds of walking should reveal something: an NPC routine, a clue, a collectible, a joke.
2. **One continuous world.** No loading screens between districts. Fast travel (jeepney) is optional convenience, not a loading mask.
3. **Fixed 2.5D camera is our superpower.** The angled orthographic camera shows only a small patch of the world at once (about 60-90 m across), so we only need to keep nearby chunks loaded.
4. **Everything data-driven.** Districts, chunks, interiors and collectibles are defined in data files so adding content never needs new code.

---

## 2. Map Size (first draft)

Units are in-game meters. The map is a schematic; actual placement is tuned in the editor.

| District | Footprint (m) | Approx. area (m²) | Character |
|---|---|---|---|
| Tabing-Ilog | 450 x 350 | 157,500 | Dense riverside homes, both banks. Act 1 home. |
| Palengke Row | 300 x 250 | 75,000 | Public market |
| Daungan | 450 x 300 | 135,000 | Old port and fish port, river mouth |
| Kampus Row | 350 x 300 | 105,000 | University belt |
| Poblacion | 350 x 350 | 122,500 | Civic center |
| Kristal Central | 400 x 350 | 140,000 | Business district |
| Villa Esperanza | 350 x 300 | 105,000 | Gated elite hills |
| Bagong Look | 500 x 300 | 150,000 | Offshore reclamation, via causeway |

- **Playable land:** about 1.0 km² in total.
- **Bounding box including bay:** about 2,400 x 2,000 m.
- **Traversal:** end to end on foot (Kampus Row to Bagong Look) is roughly 6-10 minutes, depending on walk/run speed. Target speeds: walk 3.5 m/s, run 6 m/s (stylized, game-scale).
- **Roads, rivers and bridges** connect districts so that the transitions are walkable. Show boundaries with changes in architecture, signage, sound and music, not with loading gates.

**Layout (schematic):**

```
        N
 [Kampus Row]        ~river~      [Villa Esperanza]
 [Palengke][Poblacion] ~river~ [Kristal Central]
        [   Tabing-Ilog (both banks)   ]      |causeway
          [Daungan]   ~bay~     [Bagong Look]
```

- The **Ilog Dalisay** runs north to south through the center, splitting Poblacion (west bank) from Kristal Central (east bank). Bridges and a ferry cross it.
- **Villa Esperanza** sits on high ground in the north east. Its elevation matters for flood gameplay.
- **Tabing-Ilog** sits on low ground along both banks, the most flood-exposed area.
- **Daungan** sits at the river mouth, with the port and breakwater.
- **Bagong Look** is offshore, reached by a causeway from Kristal Central. It is visible from across the city, so the player sees it growing as the plot advances.

**Verticality:** low-rise throughout except Kristal Central towers (up to about 120 m, mostly decorative facades) and Villa Esperanza's hillside. Keep walkable heights modest for the fixed camera.

---

## 3. Streaming Architecture in Godot 4

### 3.1 Chunk grid
- Divide the world into square **chunks of 128 m x 128 m** (tunable). About 60 land chunks for the full map.
- Each chunk is a scene: `res://scenes/world/chunks/chunk_<x>_<z>.tscn`, containing terrain pieces, buildings (exteriors), props, lights, nav data and spawn anchors.
- A `WorldStreamer` autoload tracks the player's chunk and keeps a **load radius** around it:
  - Radius 1 (3x3 chunks) fully loaded: geometry, props, nav, NPCs
  - Radius 2 (5x5 ring) loaded as low-detail: distant-LOD meshes only, no props, no NPC bodies
  - Beyond: unloaded
- Because the camera is orthographic and angled, radius 1 usually covers everything visible. Verify with the actual camera and tune.

### 3.2 Loading without hitches
- Use `ResourceLoader.load_threaded_request()` and `load_threaded_get()`; instance chunks over several frames (budget a few ms per frame) to avoid spikes.
- Prefetch the chunk ahead of the player's movement direction.
- Unload with a delay (hysteresis) so walking back and forth at a border does not thrash.
- Keep **always-loaded** a very low-poly "skyline" layer (distant towers, Bagong Look, hills) so the city looks continuous.

### 3.3 Level of detail and culling
- Mesh LOD and `visibility_range` (HLOD-style) on buildings and props; fade distances tuned to the camera view.
- Occlusion culling where it helps (dense Tabing-Ilog, Kristal Central).
- `MultiMeshInstance3D` for repeated props: power lines, laundry lines, crowd silhouettes, market goods, street lights.
- Merge static meshes per building when possible; atlas textures per district to cut draw calls.
- Baked lighting or lightmaps for static areas; limit real-time lights to the player's vicinity.
- Target performance: 60 FPS on a mid-range PC; define a lower budget for the web demo.

### 3.4 Navigation across chunks
- One navmesh region per chunk, with **edge connections** between neighbors so NPCs path across borders. The player moves directly (WASD or controller), so the streamer should prefetch using the player's **velocity and facing**.
- NPCs outside the active radius use the abstract "expected location by time" system from the data templates; they spawn physically when their chunk loads, at the position their schedule implies.
- Keep long-distance NPC travel abstract (they "arrive" on a timer) instead of physically simulating a cross-city walk.

### 3.5 World state vs scenes
- **Never store state in chunk scenes.** Visual variants (clogged vs cleared drains, murals, orange marks, new towers) are selected from `city_state` thresholds when a chunk loads and updated live when variables change while loaded.
- Persistent object state (opened doors, collected items, painted murals) is saved in the save file keyed by stable object IDs.
- Every placeable or collectible object needs a **stable unique ID**, never an auto-generated node name.

### 3.6 Web build warning
- Browser memory limits are tight. The **web demo should be just the vertical slice** (one district), not the full open world.
- The full open-world build targets desktop (Steam). Keep a compile-time flag for a web-light mode with lower texture sizes and a smaller load radius.
- The project uses the Compatibility renderer everywhere (ADR-0011), since Web export only supports Compatibility. The web build stays vertical-slice-only regardless; it is not a renderer limitation but a memory/content-size one.

### 3.7 Occlusion handling for the fixed camera

The fixed orthographic camera means buildings between the camera and a tracked character routinely block the view. Handle this with a test, a building fade, and a character silhouette, all tunable and debuggable.

**Occlusion test:**
- Tracked targets: the player, the current interaction/dialogue/quest target (if any), and up to a tunable `max_tracked_npcs` nearest NPCs.
- For each tracked target, cast 2-3 rays (feet, torso, head, at tunable heights) from the target toward the camera, along the camera's `-forward` direction, against a dedicated **occluder** physics collision layer. Verify the physics layer/mask setup with `verify-api` before relying on it.
- A target counts as occluded by a given building if any ray hits that building's collider.

**Building fade:**
- Every building that should fade is in the group `occluder_building` and uses one shared building shader/material with a `fade` parameter (dithered discard, no alpha sorting, so it works under the Compatibility renderer per ADR-0011).
- Verify with `verify-api` whether Compatibility supports per-instance shader uniforms (e.g. via a per-instance shader parameter or `GeometryInstance3D` instance-uniform API); if not, fall back to per-building material instances instead of one shared material.
- Each building keeps a reference count of tracked targets currently occluded by it, incremented/decremented as the occlusion test runs each frame. The building only un-fades when its count reaches zero (no tracked target behind it).
- Fade in/out is smoothed (a tunable `fade_speed`) and has a minimum hold time (`hold_time`) before un-fading, to prevent flicker when a target moves in and out of occlusion rapidly.

**Character silhouette:**
- While a tracked character is occluded, show a flat, tinted silhouette of them through the occluding building (tint color from the faction color palette in the art bible).
- The silhouette only renders while that specific character is occluded.
- Verify the depth-test-disabled rendering approach (or equivalent) under the Compatibility renderer with `verify-api` before committing to it.

**Tuning resource:** a single resource (e.g. `OcclusionTuning`) exposing `fade_alpha`, `fade_speed`, `hold_time`, `max_tracked_npcs`, ray heights, and target height, so these can be tuned without code changes.

**Debug tool:** an F1 toggle that draws the occlusion rays and lists currently-faded buildings (building ID and current reference count).

**Future interior cutaway reuse:** the building fade/occlusion system exposes an API (e.g. `request_cutaway(building_id)`) that a future seamless-cutaway interior system (Section 4.1) can call directly, instead of duplicating fade logic.

**Convention for all future buildings:** every building that can occlude a tracked target must be in the `occluder_building` group, use the shared building material (or the per-instance fallback above), and have a collider matching its visible mesh so the occlusion rays test correctly.

---

## 4. Interiors

**Recommendation: seamless cutaway interiors for most buildings, with a quick fade transition only for a few very large or complex ones. Never a loading screen.**

### 4.1 Small and medium interiors (about 90% of them): seamless
Examples: player's room, sari-sari store, carinderia, clinic, radio station, copy shop, tricycle terminal office, shops, apartments.
- Interiors are part of the **same chunk scene** as the exterior: the building is a shell with a real interior.
- When the player enters, the roof and the camera-facing walls **fade out** (shader dissolve), like classic life sims, revealing the interior. Upper floors hide when the player is on a lower floor.
- Interior lights and NPCs are activated only when the player is near or inside.
- Benefits: no transitions, NPCs visibly come and go, you can watch scenes through windows, and schedules stay consistent.
- Keep interiors small (a few rooms) to protect performance.

### 4.2 Large or complex interiors (about 10%): pocket instances with a fast fade
Examples: City Hall, Cathedral, Skybridge Mall, Meridian Tower BPO floors, Hall of Records, Villa Esperanza mansions.
- Stored as separate scenes, **preloaded in the background** when the player approaches the door (threaded load).
- Entering triggers a **short fade (about 0.3-0.5 s)** and a teleport to the interior pocket, with no loading screen. If the preload is not ready (rare), show a brief animated door/footstep transition instead of a loading bar.
- Interior pockets can be located in an empty region far outside the map bounds, or below the world.
- Benefits: allows bigger and more detailed interiors, frees memory, and avoids huge building meshes with hidden rooms.

### 4.3 Data for interiors (`/data/locations/interiors.json`)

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

NPC schedules refer to interior anchors the same way they refer to outdoor anchors, so the same schedule system works indoors and outdoors.

---

## 5. Points of Interest Density Targets

To keep the world dense, aim per district (full game):
- 8-12 enterable buildings (small ones seamless, a few large pocket interiors)
- 4-6 named NPCs plus 10-20 ambient NPCs
- 2-3 side quests and 1-2 main web nodes
- 1-2 discoverable QoL NPCs
- 10-15 collectibles (see Section 6)
- 2-3 mini-activities (see Section 7)
- Landmark and "weenie" visuals: a unique skyline silhouette per district so the player always knows where they are

Vertical slice target (Tabing-Ilog portion): 12 enterable buildings, 5 main NPCs, 2 discoverable NPCs, 2 side quests, about 10 collectibles, 1-2 mini-activities.

---

## 6. Collectibles (tied to systems, not filler)

Principle: every collectible should do something: tell story, unlock convenience, change relationships or give cosmetic expression. Avoid pure checklist clutter. Cap per district to keep exploration meaningful.

| Collectible | Where and how | What it gives |
|---|---|---|
| **Tita Nena's pages** (Kuwaderno pages) | Hidden or given through quests, some require trust or influence routes | Main mystery clues, alternate truths, possible forgeries |
| **Tsismis snippets** | Overheard gossip at the poso, market, plaza, radio calls | Rumor material, hints for hidden NPCs and side quests |
| **Luning Then photos** | Old photographs found in shops, homes, the Hall of Records | City lore, history of the river and port, unlocks gallery |
| **Pasalubong keepsakes** | Gifts from migrants and OFW families, regional trinkets from many provinces | Home decoration, relationship boosts, showcases regional diversity |
| **Stray cats and dogs (the Pusa and Askal dex)** | Wander on routines, appear at specific times and weather | Befriend or photograph; Stray-Cat Lady reveals shortcuts as you progress |
| **Street art and murals** | Hidden walls and alleys; player can add murals when cohesion is high | City state boost, cosmetic city changes, community pride |
| **Merienda map entries** | Street food tasted across districts (fish balls, taho, halo-halo, etc., with fictional vendor brands) | Small need boosts, vendor friendships, recipe unlocks |
| **Jeepney art panels** | Painted jeepneys driving routes | Cosmetic unlocks, fast-travel stops |
| **Lost-and-found items** | Dropped by NPCs; return them to owners | Favors, debts, relationship gains |
| **Radio cassettes and dedications** | Radyo Ilog archives and callers | Music, story snippets, unlocks request line |
| **Outfit pieces** | Tailor Auntie, markets, quest rewards | Customization, disguise options |

### 6.1 Collectible data template (`/data/collectibles/<id>.json`)

```json
{
  "id": "luning_then_photo_001",
  "category": "luning_then",
  "name_key": "col.luning_then.001.name",
  "description_key": "col.luning_then.001.desc",
  "district": "daungan",
  "location": { "chunk": "chunk_4_7", "object_id": "obj_fish_port_wall_photo" },
  "visibility": "hidden",
  "reveal_hint": "rumor_old_photo_at_port",
  "requires": { "any": [ { "trust_gte": 15 }, { "flag": "asked_sister_agnes_about_port" } ] },
  "on_collect": [
    { "add_collectible": "luning_then_photo_001" },
    { "add_clue": "port_before_reclamation" }
  ],
  "set": "luning_then_photos",
  "rarity": "common"
}
```

Sets (`/data/collectibles/sets.json`) define rewards for completing groups:

```json
{
  "sets": [
    {
      "id": "luning_then_photos",
      "name_key": "set.luning_then",
      "count": 12,
      "rewards": [
        { "at": 4, "effects": [ { "unlock_service": "photo_gallery_view" } ] },
        { "at": 12, "effects": [ { "add_clue": "city_founding_secret" }, { "set_flag": "luning_historian" } ] }
      ]
    }
  ]
}
```

Collection state is saved as a list of collected IDs. Collectibles respect world state (a mural collectible can vanish if the wall is demolished, creating a missable-but-reconstructible moment; make missable content rare and flagged clearly in the data).

---

## 7. Extra Content and Mini-Activities

Optional activities that give life, needs and relationships a reason to exist. Keep each small and data-driven.
- **Street games:** tumbang preso, sipa, pickup basketball, pusoy and card games, with simple, quick mini-games
- **Karaoke night:** a rhythm or pitch mini-game with NPC friends and rivals (use original songs)
- **Cooking and carinderia shifts:** timed cooking jobs
- **Fishing at the Breakwater** and fish-port sorting jobs
- **Tricycle and jeepney delivery gigs:** short route jobs that also reveal shortcuts
- **Photography mode:** a camera tool that records Luning Then comparisons, street art and animals
- **Home customization:** decorating the rented room with keepsakes and found items
- **Community projects:** drainage fixes, feeding programs, murals, clean-up drives, which also move city state variables
- **Fiesta events:** performances, contests, food stalls
- **Night market and tiangge:** trading, rumor buying, bargaining

Each mini-activity should have: needs effects, a skill or reputation tie-in, a collectible tie-in, and at least one funny NPC interaction.

---

## 8. Build Order for the Open World (add to the main prompt sequence)

1. **Chunk streaming prototype:** 3x3 chunk test world with placeholder boxes, async loading, and a debug overlay (loaded chunks, frame time, memory).
2. **Navmesh across chunks:** verify NPC pathing across borders, and that the player walks seamlessly across chunk boundaries at run speed.
3. **Seamless cutaway interior:** one building with a fading roof and walls and interior NPC activity.
4. **Pocket interior with fast fade:** one large interior with preloading.
5. **Skyline layer and LOD:** distant low-poly city shapes, with LOD fade tuned.
6. **District visual variants** from city state thresholds when chunks load.
7. **Collectible framework:** IDs, saving, sets, rewards, UI gallery in the Kuwaderno.
8. **First mini-activity** and photography mode.
9. Performance pass on a mid-range machine; define web-light mode for the demo.

**Debug tools to build early:** chunk overlay, teleport to any chunk or location ID, forced load radius, memory and frame graphs, "show all collectibles" toggle.

---

## 9. Open Decisions

1. Final chunk size (128 m vs 96 m vs 160 m) after profiling.
2. How tall Kristal Central towers must be physically vs faked with a skyline layer.
3. Which interiors are seamless and which are pocket instances, decided per building after prototype performance tests.
4. Total collectible count and set rewards (aim for quality over quantity).
5. Day/night and weather effects on streaming budgets (rain, flood water shaders).
6. Whether Bagong Look is fully walkable from the start or unlocked and expanded as the story advances.
