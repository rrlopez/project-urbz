# Plan: Step 2 — Player movement and InputMap
Goal: direct camera-relative CharacterBody3D movement (keyboard + controller), InputDevice autoload, F2 input debug overlay.
Sources: prompt_sequence "Prompt 2"; systems/input-controls.md; ADR-0010.

## Files
- project.godot: [input] already has all 17 actions incl. zoom_in/zoom_out, time_slower/time_faster. Audit bindings vs card table only; add missing ones (e.g. Q/R, LB/RB quick-use has no action name -> question). Add debug action (name/binding pending Q2).
- scripts/player/player_controller.gd (new): CharacterBody3D; reads input, applies accel/decel, gravity, move_and_slide. Movement only.
- scripts/player/movement_math.gd (new, class_name MovementMath, static funcs): camera_relative_dir(input: Vector2, cam_basis: Basis) -> Vector3; apply_deadzone/scale; approach_velocity(current, target, accel, delta). Pure, unit-testable.
- Movement tuning file (new, path/format pending Q1): walk 3.5, run 6.0, accel, decel, deadzone.
- scenes/characters/player_placeholder.tscn: root -> CharacterBody3D + CollisionShape3D (capsule), attach controller.
- scripts/core/input_device.gd (fill stub): enum Device {KEYBOARD_MOUSE, CONTROLLER}; _input classifies events; emits on change.
- scripts/core/event_bus.gd: add `signal input_device_changed(device: int)` (per gdscript.md, emit via EventBus).
- scripts/ui/input_debug_overlay.gd + scenes/ui/input_debug_overlay.tscn (new): CanvasLayer Label; shows device + pressed actions; toggled by debug action.
- scenes/districts/tabing_ilog_test.tscn: instance overlay; ensure ground/buildings have collision; camera target = player.

## Data/schema
None (/data not used; engine config). Tuning file is config, not content.

## Signals/autoloads
EventBus.input_device_changed(device). InputDevice autoload (exists in project.godot). Overlay listens on EventBus; no direct refs.

## Tasks (ordered)
1. Audit project.godot actions vs card table; fix mismatches; add debug action.
2. Write MovementMath + tests.
3. Tuning config file + loader in player_controller (exported path or const res path).
4. Convert player scene to CharacterBody3D; controller with gravity, floor_max_angle default, move_and_slide.
5. InputDevice classification logic (pure func classify(event) -> Device) + change signal + tests.
6. Debug overlay scene, toggle, active-action list from InputMap.get_actions().
7. Wire into tabing_ilog_test; manual test per prompt; run bash tools/check_all.sh.

## Tests
- tests/unit/test_input_map.gd: each card action exists with listed bindings (card "Required tests").
- tests/unit/test_movement_math.gd: camera-relative dir for fixed yaw; deadzone; analog magnitude scaling; accel/decel convergence; run vs walk speed.
- tests/unit/test_input_device.gd: key/mouse event -> KEYBOARD_MOUSE; joypad button/motion above deadzone -> CONTROLLER; small stick drift ignored; signal only on change.

## Godot APIs to verify (verify-api, record in docs/reference/godot-api-notes.md)
Input.get_vector(neg_x,pos_x,neg_y,pos_y,deadzone); InputMap.get_actions/action_get_events/action_get_deadzone; CharacterBody3D.move_and_slide, floor_max_angle, floor_snap_length, get_gravity() (4.3+?) vs ProjectSettings physics/3d/default_gravity; InputEventJoypadMotion axis_value; Input.is_action_pressed; ConfigFile vs Resource loading; GUT signal asserts (watch_signals/assert_signal_emitted).

## Risks
- Orthographic yaw: flatten camera basis to XZ, else movement skews.
- Joypad motion noise may flip device every frame; needs threshold (value pending Q4).
- Esc bound to both cancel and pause (card table) — context conflict.

## Open questions (add to docs/wiki/open-questions.md)
Q1. Movement tuning file path/format (card: "config file (path TBD)"); also accel/decel values unspecified.
Q2. Debug overlay toggle: new action name (e.g. debug_toggle) and binding F2 only? Dev builds only?
Q3. time_slower/time_faster exist in card + project.godot but not in Prompt 2 list: keep (assumed yes, already present).
Q4. Dead zone value and device-switch stick threshold unspecified ("radial dead zones, adjustable").
Q5. Quick-use/switch tab (Q/R, LB/RB) has no action name; out of scope this step?
Q6. Run hold vs toggle accessibility option: hold only for now?
Q7. Soft push of NPCs: no NPCs yet; wall slide only this step?
