# Plan: Step 21A - Camera occlusion handling

## Goal
Prompt 21A / world_layout 3.7: occlusion test (rays from tracked targets toward the ortho camera on an occluder layer), per-building dithered fade with ref counting + hold time, tinted silhouette of occluded characters, `OcclusionTuning` resource, debug toggle (rays + faded list), `request_cutaway(building_id)` stub, occluder_building convention. Test: target behind a building fades only that building, silhouette shows, stays faded while any target is behind it, debug view works.

## Files
- New: scripts/occlusion/occlusion_tuning.gd (`class_name OcclusionTuning extends Resource`: fade_alpha, fade_speed, hold_time, max_tracked_npcs, ray_heights: PackedFloat32Array, target_height) + resources/occlusion/occlusion_tuning.tres (placeholder values, logged as open question).
- New: scripts/occlusion/occlusion_logic.gd (pure, no scene: target selection, ref-count diff per building, fade step with hold timer) - unit-testable core.
- New: scripts/occlusion/occlusion_manager.gd (node in district scene, not autoload: owns raycasts via `PhysicsDirectSpaceState3D.intersect_ray`, applies fade, toggles silhouettes; exposes `request_cutaway(building_id)` / `release_cutaway(building_id)` as ref-count holders with no cutaway visuals).
- New: assets/shaders/occluder_building.gdshader + assets/materials/occluder_building.tres (shared; `fade` uniform, screen-space dither discard, opaque pipeline).
- New: assets/shaders/occlusion_silhouette.gdshader (unshaded, flat tint uniform, depth test disabled) applied as a `material_overlay` or toggled child mesh on characters (pick after verify).
- New: scripts/occlusion/occlusion_debug.gd (debug-build-only overlay: ImmediateMesh/lines for rays, Label list `building_id: count`).
- Change: project.godot (3d_physics layer name `occluder` on a free layer; new InputMap action `occlusion_debug_toggle` bound to F3), scenes/districts/tabing_ilog_test.tscn (add OcclusionManager; put existing buildings in group `occluder_building`, shared material, collider on occluder layer matching visible mesh; add a stable `building_id` export/meta), scripts/districts/tabing_ilog_test.gd (wire debug overlay), player/NPC scenes (silhouette hook, faction tint source).
- New docs: docs/wiki/systems/occlusion.md (spec card: the occluder_building convention for future building authors, layer number, tuning fields, cutaway API); index.md entry; godot-api-notes.md entries for each verify below.

## Data / schema
None. Rendering/physics only, no /data content. Faction tint mapping may need data (Open q3).

## Signals / autoloads
No new autoload. Optional EventBus signals `building_fade_changed(building_id, faded)` only if a listener needs it (none in this step; skip unless reviewer asks). Interaction/dialogue/quest target read from existing EventBus signals (`interact_target_changed`, dialogue start/end) - confirm names in event_bus.gd before coding.

## Godot APIs to verify (verify-api, BEFORE tasks 3-5)
1. Physics layers: `CollisionObject3D.collision_layer/mask`, `set_collision_layer_value`, `layer_names/3d_physics/layer_N` in project.godot; `PhysicsRayQueryParameters3D.create(from,to,mask,exclude)`, `collide_with_areas`, result `collider`.
2. Per-instance uniforms in Compatibility: `instance uniform` in spatial shaders + `GeometryInstance3D.set_instance_shader_parameter`. If unsupported/broken under `--rendering-driver opengl3`, fall back to per-building `material.duplicate()` (still one shader).
3. Dithered discard in Compatibility: `FRAGCOORD`, `discard` in fragment, no `ALPHA` write (keeps opaque sorting).
4. Silhouette: `render_mode depth_test_disabled, unshaded` in Compatibility; `GeometryInstance3D.material_overlay`; `render_priority`. Confirm it draws over the building but not when unoccluded (toggle per character).
5. Camera: `Camera3D.global_transform.basis.z` (=-forward) for ray direction with ortho projection; `Engine`/`OS.is_debug_build()` for debug gating.
Empirical check each via headless spike scene per commands.md; record in docs/reference/godot-api-notes.md.

## Ordered tasks
1. Run verify 1-5 with a spike scene; record notes. Stop and report if 2 or 4 fail without a fallback.
2. OcclusionTuning resource + .tres; test defaults load.
3. OcclusionLogic: `select_targets(player, focus_target, npcs, max_n)` nearest-N; `update_counts(prev, hits_by_target) -> counts`; `step_fade(state, occluded, delta, tuning)` with hold timer. Unit tests.
4. Occluder layer + building shader/material; convert slice buildings; headless load check under opengl3.
5. OcclusionManager: per physics frame build rays (target pos + each ray height, toward camera along +basis.z, length covering ortho distance), collect hit buildings, feed logic, apply fade param.
6. Silhouette shader + per-character toggle driven by "occluded this frame".
7. `request_cutaway`/`release_cutaway` stubs adding a synthetic ref; test that a cutaway hold keeps the building faded.
8. Debug overlay (rays, list); gated to debug builds.
9. Spec card occlusion.md, index, open-questions entries, status.

## Tests
test_occlusion_logic (nearest-N, ref count up/down across two targets, un-fade only at zero, hold time prevents flicker, fade clamps to fade_alpha), test_occlusion_tuning, test_occlusion_manager (scene test: box building on occluder layer between camera and target -> that building only faded; second unrelated building unchanged), test_cutaway_stub. Manual: slice walk-behind check + debug view. `bash tools/check_all.sh` passes.

## Risks
- Existing slice buildings may have colliders not matching visible mesh (recent fixes to building colliders); rays could miss or overhit.
- Per-instance uniforms or depth_test_disabled may misbehave on web/opengl3 despite headless load passing (headless does not render pixels).
- Ray cost: (1 + 1 + N) targets x 3 rays per frame; fine for small N.

## Open questions (log in open-questions.md)
1. ~~Debug toggle key: F1 is taken by the clock debug panel.~~ Resolved with the user: use F3 instead (new InputMap action, not a rebind of F1/F2).
2. Placeholder tuning values (fade_alpha, fade_speed, hold_time, max_tracked_npcs, ray heights, target height) are not specified.
3. Silhouette tint: art bible gives 3-color palettes per faction, not one tint; and NPC-to-faction mapping source (NPC data field?) is unspecified. Player's tint?
4. "Quest target" as a tracked target: which object is it (quest node location anchor? NPC?) - no existing hook defines it.
5. Should non-building occluders (trees, props, walls) ever fade, or buildings only?
6. Interaction with Step 22 WorldStreamer: buildings discovered by group at chunk load; manager must tolerate freed buildings. Confirm no streaming-specific behavior needed now.
