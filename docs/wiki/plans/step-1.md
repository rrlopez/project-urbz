# Step 1 plan: Project setup and camera

## Goal
Runnable test district `tabing_ilog_test`: flat ground, box buildings, basic light, placeholder capsule player, orthographic ~45 deg camera that smoothly follows the player and zooms within limits.

## Files
- Create `scenes/districts/tabing_ilog_test.tscn`
- Create `scenes/characters/player_placeholder.tscn` (no script; movement is Prompt 2)
- Create `scenes/objects/follow_camera.tscn` + `scripts/camera/follow_camera.gd` (class `FollowCamera`)
- Create `tests/unit/test_follow_camera.gd`
- Modify `project.godot`: none required. Autoloads EventBus, GameState already registered (verified lines 19-20). Optional: `run/main_scene` (see Open questions).

## Data / schema
None. No content at this step.

## Signals and autoloads
No new signals. EventBus/GameState untouched. Camera references its target via exported NodePath (scene-local wiring, not a system link).

## Scene tree: tabing_ilog_test (Node3D)
- WorldEnvironment (Environment: ambient light, background color)
- DirectionalLight3D (angled sun, shadows on)
- Ground: StaticBody3D > MeshInstance3D (PlaneMesh ~60x60) + CollisionShape3D (BoxShape3D thin)
- Buildings: Node3D > 4-6 StaticBody3D, each MeshInstance3D (BoxMesh, varied sizes) + CollisionShape3D
- Player: instance player_placeholder.tscn (CharacterBody3D > MeshInstance3D CapsuleMesh + CollisionShape3D CapsuleShape3D), origin at feet
- FollowCamera: instance follow_camera.tscn, target = ../Player

## Camera approach (follow_camera.gd, extends Camera3D)
- `projection = PROJECTION_ORTHOGONAL`; `size` = zoom value.
- Exports: target_path, pitch_deg (45), yaw_deg (45), distance, follow_speed, zoom_min, zoom_max, zoom_step, zoom_speed.
- Fixed rotation set once in `_ready`; offset vector computed from pitch/yaw/distance.
- `_process`: position lerps toward target.global_position + offset using frame-rate-independent factor `1 - exp(-follow_speed * delta)`; `size` lerps toward target_size.
- Zoom from InputMap `zoom_in`/`zoom_out` (already defined) via `Input.is_action_pressed` / `_unhandled_input` `is_action_pressed`; target_size clamped with `clampf(zoom_min, zoom_max)`.
- Pure helpers for tests: `compute_offset() -> Vector3`, `clamp_zoom(v: float) -> float`.
- Zoom stays an ortho `size` change; no panning.

## Ordered tasks
1. Confirm autoloads registered (done in plan read; re-check only).
2. Build player_placeholder.tscn; open in editor, verify capsule sits on ground.
3. Write follow_camera.gd with helpers + comments; scene file.
4. Build tabing_ilog_test.tscn per tree; wire target.
5. Add GUT test; run `bash tools/check_all.sh`.
6. Manual test: F6 on scene, zoom with wheel/Z/X/right stick; move player node in editor remote tree to see follow (no movement yet).

## Tests
- clamp_zoom respects min/max; compute_offset at pitch 45 gives equal height/horizontal components; projection is orthogonal after `_ready`; follow converges toward target after several simulated `_process(delta)` calls.

## APIs to verify (verify-api)
Camera3D.projection / PROJECTION_ORTHOGONAL / size; Camera3D.current; ortho near/far clipping with Compatibility renderer; DirectionalLight3D shadows in gl_compatibility; WorldEnvironment ambient in Compatibility; `clampf`, `exp`; Input.is_action_just_pressed for mouse wheel events in InputMap.

## Run instructions (to give user)
Open Godot 4.7 > Import > select `project.godot` > Edit. Open `scenes/districts/tabing_ilog_test.tscn`, press F6 (Run Current Scene). Zoom with mouse wheel or Z/X or right stick.

## Risks
- Player cannot move yet, so "follows the player" is only demonstrable by moving the node at runtime (Remote tree) or a test; full check comes in Prompt 2.
- Ortho near clip can cut geometry if distance is too small.

## Open questions (add to docs/wiki/open-questions.md)
1. Exact camera values: pitch (45 assumed from "about 45"), yaw, zoom min/max (world layout says ~60-90 m visible: is that the max zoom-out?), follow smoothing speed.
2. Should camera tuning live in a /data config file (Prompt 2 uses one for speeds) or as exports for now?
3. Should tabing_ilog_test be set as `run/main_scene`?
4. Camera nudge / look-ahead (brief 3A, optional): out of scope here; confirm deferred.
