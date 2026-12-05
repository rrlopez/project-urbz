# Spec card: camera occlusion handling

## Purpose
The fixed orthographic camera routinely puts buildings between the camera and a tracked character. Fade the occluding building, show a tinted silhouette of the character through it, and expose the same fade/ref-count machinery as an API a future seamless-cutaway interior system can reuse.

## Data files and schema sections
None (rendering/physics only, no `/data` content). Tuning lives in `resources/occlusion/occlusion_tuning.tres` (schema: `scripts/occlusion/occlusion_tuning.gd`, `OcclusionTuning` resource):
- `fade_alpha` (float): the `fade` shader uniform's upper bound (fully faded).
- `fade_speed` (float): fade units/second.
- `hold_time` (float): seconds a building stays faded after its last tracked target leaves occlusion, before it's allowed to un-fade.
- `max_tracked_npcs` (int): nearest-N NPCs tracked in addition to the player and the focus target.
- `ray_heights` (PackedFloat32Array): ray origin heights (feet/torso/head) relative to a target's feet.
- `target_height` (float): fallback height estimate.

## The `occluder_building` convention (for building authors)
Every building that should fade when it blocks a tracked target must, in its scene:
1. Be in the `occluder_building` group.
2. Use the shared `res://assets/materials/occluder_building.tres` `ShaderMaterial` as its `MeshInstance3D`'s `surface_material_override` (one shader, `assets/shaders/occluder_building.gdshader`; per-building color and fade are `instance uniform`s set via `GeometryInstance3D.set_instance_shader_parameter`, not separate `Material` resources).
3. Set a stable id via `metadata/building_id` (string) on the `StaticBody3D` root; falls back to the node's own name if unset.
4. Optionally set `metadata/occluder_color` (Color) for its own `albedo_color` instance uniform; a district script (e.g. `tabing_ilog_test.gd`'s `_apply_occluder_building_colors`) applies it once at `_ready`.
5. Have a `collision_layer` bit set on physics layer 3 (`project.godot` `layer_names/3d_physics/layer_3 = "occluder"`), in addition to whatever layer it needs for normal player/NPC collision (e.g. `collision_layer = 5` = layer 1 + layer 3).
6. Have a `CollisionShape3D` matching its visible mesh, so occlusion rays test correctly.
7. Nothing else to do for shadows: a district script's `_ready` (e.g. `tabing_ilog_test.gd`'s `_setup_occluder_building_shadows`) calls `OccluderBuildingShadowSetup.setup(building_node)` once per `occluder_building`-group node, which automatically adds a `ShadowMeshInstance3D` sibling (same `mesh` resource, opaque `StandardMaterial3D`, `cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY`) and turns the original `MeshInstance3D`'s own `cast_shadow` off. This fixes a real playtest bug (2026-12-04): `occluder_building.gdshader`'s dithered `discard` also discarded fragments in the shadow-map pass, so a fading building's own cast shadow faded along with it. The shadow-only mesh is never faded, so the building always casts its normal, full shadow regardless of `fade` - see `scripts/occlusion/occluder_building_shadow_setup.gd` and `docs/reference/godot-api-notes.md`'s 2026-12-04 entry for the verified API.

## Rules and numbers
- **Occlusion test:** tracked targets are the player, the current interaction/dialogue target (`EventBus.interact_target_changed`'s resolved `Node3D` — a `TalkArea`'s parent `NpcCharacter` for NPCs; no distinct "quest target" hook exists yet, open-questions.md q4), and the nearest `max_n` NPCs under the district's NPCs container. Selection is `OcclusionLogic.select_targets` (pure, unit-tested). **Temporary deviation (2026-12-04 playtest fix, open-questions.md):** `OcclusionManager` still selects NPCs via `select_targets` but does not cast fade-triggering rays for them — only the player and the focus target feed `OcclusionLogic.update_counts`/the ref-count/fade step (and, since no rays are cast for them, NPCs also don't toggle their own occlusion silhouette right now). This was fixed in response to a real bug: a building's own stationed NPC (e.g. Lola Pacing at sari_sari_store, Kapitan Gar at barangay_hall) sits just outside its own building's footprint on exactly this camera's diagonal ray direction, so the building was self-occluding from its own resident NPC regardless of the player's position.
- Per target, `OcclusionManager` casts one ray per `tuning.ray_heights` entry from the target's position+height, along the camera's `basis.z` (its backward direction — confirmed empirically, godot-api-notes.md 2026-12-04; this is a parallel-ray cast, correct for an orthographic camera, not a ray-to-camera-position cast which would be perspective-like), against physics layer 3 only (`OcclusionManager.OCCLUDER_MASK`).
- **Fade/ref-count:** `OcclusionLogic.update_counts` tallies, per building, how many tracked targets currently have a ray hit on it (buildings that drop to zero are still carried over at count 0 so their hold timer can run). `OcclusionLogic.step_fade`/`step_building_fade` step each building's `fade` toward `tuning.fade_alpha` while ref_count > 0, and away from it (after `hold_time` elapses with ref_count == 0) otherwise; a building fully at 0 fade with no ref and no hold remaining is dropped from state.
- **Dithered fade rendering:** `occluder_building.gdshader`'s `fragment()` discards per-pixel using a 4x4 Bayer dither matrix compared against the `fade` instance uniform — no `ALPHA` write, so the building stays on the opaque depth-draw pipeline (no alpha sorting), required under the Compatibility renderer (ADR-0011).
- **Baseboard (never fades):** `occluder_building.gdshader` also has a shared (non-instance) `baseboard_height` uniform (meters, default `0.6`, placeholder to tune — open-questions.md 2026-12-04). `vertex()` passes each vertex's world-space Y (via `MODEL_MATRIX`) to `fragment()` as a varying; any fragment at or below `baseboard_height` (world Y measured from the scene's ground plane, Y=0 — every current `occluder_building` sits with its base there) skips the dither-discard entirely and stays fully opaque, so a faded building still reads as a bounded footprint on the ground (the user's "visible footing" request).
- **Silhouette:** any tracked target node with a `set_occlusion_silhouette(occluded: bool)` method (implemented by `NpcCharacter` and `PlayerController`) gets it called on a per-frame occluded-state change; it drives `assets/shaders/occlusion_silhouette.gdshader`'s `tint_color` instance uniform (alpha 0.6 when occluded, 0.0 otherwise) on a `material_overlay` that's always assigned (`render_mode unshaded, depth_test_disabled, blend_mix`, so it always draws over the occluding building regardless of depth, but is invisible at alpha 0). Tint is one flat color per NPC faction (`NpcCharacter.FACTION_SILHOUETTE_TINTS`, same palette as `FACTION_COLORS`) or a placeholder protagonist color for the player — not the art bible's full 3-color-per-faction palette (open-questions.md q3, placeholder).
- **Debug overlay:** `OcclusionDebug` (instantiated only when `OS.is_debug_build()`, like `InputDebugOverlay`/`DebugPanel`), toggled by the `occlusion_debug_toggle` InputMap action (bound to F3 — F1/F2 are already the clock debug panel/input debug overlay). Draws this frame's rays (`ImmediateMesh`, `PRIMITIVE_LINES`) and a `Label3D` list of `building_id: ref_count`.
- **Cutaway reuse stub:** `OcclusionManager.request_cutaway(building_id)` / `release_cutaway(building_id)` add/remove a synthetic ref-count hold on a building (merged into that frame's occlusion counts before `step_fade`), keeping it faded with no tracked target behind it and no cutaway visuals of its own. A future seamless-cutaway interior system (systems/interiors.md, world_layout.md section 4.1) calls these directly instead of duplicating fade logic.
- Buildings are rediscovered from the `occluder_building` group every frame, tolerating a building freed/streamed out since the last frame (relevant once Step 22's chunk streaming lands; open-questions.md q6 — no streaming-specific behavior implemented yet).
- Non-building occluders (trees, walls, props) are out of scope for now; only `occluder_building`-group nodes fade (open-questions.md q5).

## Interfaces
- `OcclusionTuning` (`scripts/occlusion/occlusion_tuning.gd`): tuning resource, see above.
- `OcclusionLogic` (`scripts/occlusion/occlusion_logic.gd`): pure, scene-free. `select_targets(player_id, player_pos, focus_id, focus_pos, npcs, max_n) -> Array`; `update_counts(prev, hits_by_target) -> Dictionary`; `step_building_fade(state, ref_count, delta, tuning) -> Variant`; `step_fade(state, occluded, delta, tuning) -> Dictionary`.
- `OcclusionManager` (`scripts/occlusion/occlusion_manager.gd`, a per-district `Node`, not an autoload): owns the physics-frame raycasting and fade/silhouette application. Exports `tuning`, `player_path`, `npcs_path`, `camera_path`. Public: `request_cutaway(building_id)`, `release_cutaway(building_id)`. Listens to `EventBus.interact_target_changed`.
- `OcclusionDebug` (`scripts/occlusion/occlusion_debug.gd`): reads `OcclusionManager.debug_last_rays`/`debug_last_counts`.
- `NpcCharacter.set_occlusion_silhouette(occluded: bool)`, `PlayerController.set_occlusion_silhouette(occluded: bool)`: silhouette hook, duck-typed (checked via `has_method`) by `OcclusionManager`.

## Required tests
- `test_occlusion_logic.gd`: nearest-N selection, ref-count tally across targets, fade step (increments/clamps/hold-time/drop-when-fully-unfaded).
- `test_occlusion_tuning.gd`: resource defaults and `.tres` load.
- `test_occlusion_manager.gd`: scene test — a box building on the occluder layer between the camera and a tracked target fades only that building; an unrelated building stays unfaded.
- `test_cutaway_stub.gd`: a cutaway hold fades a building with no tracked target behind it; `release_cutaway` lets it un-fade.
- `test_npc_character.gd`/`test_player_controller.gd`: silhouette tint alpha toggles with `set_occlusion_silhouette`.
- `test_occluder_building_shadow_setup.gd`: a shadow-only sibling mesh is added with `cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY`, the original mesh's `cast_shadow` is turned off, both share the same `mesh` resource, setup is idempotent, and a node without a `MeshInstance3D` child is a no-op.
- Manual (not covered by the above, needs a human playtest pass per docs/playtest-script.md): walking the player behind a slice building to visually confirm the fade/silhouette read correctly, and the F3 debug view shows rays + the faded-building list, **and** that the building's cast shadow on the ground stays full-strength (does not fade/flicker) while the building itself fades (2026-12-04 playtest bug fix — not pixel-verifiable headless).

## Source refs
- docs/design/UGNAYAN_world_layout.md section 3.7.
- docs/wiki/plans/step-21A.md.
- docs/reference/godot-api-notes.md, 2026-12-04 "Occlusion handling APIs for Step 21A" entry and the same-date "building-shadow-disappears-with-fade bug fix" entry.
- docs/wiki/open-questions.md, "Step 21A" entries (tuning placeholders, silhouette tint source, quest-target definition, non-building occluders, Step 22 streaming interaction — all open for playtest/human decision).
