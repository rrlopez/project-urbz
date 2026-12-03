# Spec card: input-controls

## Purpose
Direct, camera-relative player movement, fully playable keyboard-only or controller-only. Mouse optional, never required. Context-sensitive interaction (no point-and-click needed).

## Data files and schema sections
None (input is engine config, not /data content). Rebind settings saved to a config file (path TBD).

## Rules and numbers (design brief 3A, ADR-0010)
- Movement: camera-relative; walk ~3.5 m/s, run ~6 m/s (run is a hold modifier).
- Interaction: game finds nearest valid interactable/NPC in front of the player within a short radius, highlights it (outline + floating prompt with device-correct glyph). Interact performs default action or opens a navigable action list (stick/D-pad or W/S + confirm).
- Auto-walk only when the target is far; otherwise action happens in place.
- Optional hold-to-confirm for risky actions (example: handing Kuwaderno page to Atty. Matibag).
- Dialogue choices: up/down + confirm; number keys 1-4 (keyboard, dialogue only, per ADR-0010); face buttons (controller).
- Every menu is focus-navigable (Godot Control focus + focus neighbors).
- Context-aware glyphs swap instantly on last-used-device change.
- Rebindable via Godot InputMap + settings screen.
- Controller: radial dead zones, adjustable sensitivity, vibration on/off, Steam Input compatible, Steam Deck friendly (readable text, no tiny buttons).
- Mouse optional: hover/click works in menus; click-to-move is a later, off-by-default setting.
- Accessibility: hold-vs-toggle run, larger text, colorblind-safe highlights, reduce screen shake, subtitle size.
- NPC collision with player is soft (gentle push/slide); NPCs use navmesh, player does not.

## InputMap actions (verified in project.godot, Phase 2 + ADR-0010)
move_up, move_down, move_left, move_right, run, interact, secondary, cancel, notebook, map, pause, zoom_in, zoom_out, photo_mode, time_toggle, time_slower, time_faster.

| Action | Keyboard | Controller |
|---|---|---|
| Move | WASD / arrows | Left stick / D-pad |
| Run (hold) | Left Shift | Right trigger |
| Interact/confirm | E, Enter | A |
| Cancel/back | Esc, Backspace | B |
| Secondary (talk) | F | X |
| Notebook (Kuwaderno) | K, Tab | Y |
| Map | M | Select/View |
| Pause | Esc | Start |
| Quick-use/switch tab | Q / R | LB / RB |
| Zoom | Mouse wheel, Z/X | Right stick up/down |
| Photo mode | P | D-pad down |
| Time pause/resume | Space | D-pad up |
| Time slower/faster | - / = | D-pad left/right |

## Interfaces
- Autoload: `InputDevice` (scripts/core/input_device.gd, `class_name InputDeviceAutoload`) — classifies keyboard/mouse vs controller input (`classify_event()`, static/pure), tracks last-used device (`set_device()`), emits `EventBus.input_device_changed(device)` only on actual change. Joypad motion dead zone / device-switch threshold: 0.2.
- Signal: `EventBus.input_device_changed(device: int)` (scripts/core/event_bus.gd).
- Interaction (Step 3): `EventBus.interact_target_changed(target)`, `action_list_requested(target)`, `action_started(object_id, action_id, duration_s)`, `action_progress(ratio)`, `action_finished(object_id, action_id)`. Nearest-target math in `scripts/interaction/interaction_math.gd` (`InteractionMath`, static); detection via `scripts/interaction/interaction_detector.gd` on the player, 2.0m radius / 120deg forward cone (`resources/interaction_tuning.tres`). Glyphs: `scripts/ui/input_glyphs.gd` (`InputGlyphs`, static), text-only (keyboard key label via `OS.get_keycode_string`, generic controller face-button names), no icon table yet. Action list menu: `scripts/ui/action_list_menu.gd` (focus-navigable, mouse hover/click, `cancel` consumed via `set_input_as_handled` before `pause` can see it). Action execution: `scripts/interaction/action_runner.gd` (lock via `player_controller.gd`'s `input_locked` flag, optional auto-walk via `move_toward_point()`, timed progress, hold-to-confirm for `risky: true` actions, console-print effects — no real DataRegistry/condition-effect-engine/needs wiring yet).
- Movement math: scripts/player/movement_math.gd (`MovementMath`, pure static functions) — `camera_relative_direction()`, `apply_deadzone()`, `approach_velocity()`.
- Player: scripts/player/player_controller.gd (`PlayerController`, CharacterBody3D) — reads tuning from `resources/movement_tuning.tres` (`scripts/resources/movement_tuning.gd`: walk_speed 3.5, run_speed 6.0, acceleration 20.0, deceleration 25.0; placeholders, tune in playtest), run is a hold modifier, gravity + move_and_slide for soft wall/prop collision.
- Debug overlay: scripts/ui/input_debug_overlay.gd + scenes/ui/input_debug_overlay.tscn, toggled by new `debug_toggle` action (F2, keyboard only), instantiated only when `OS.is_debug_build()` is true (wired in scripts/districts/tabing_ilog_test.gd).
- New InputMap actions this step: `debug_toggle` (F2), `tab_previous` (Q / LB), `tab_next` (R / RB).
- Known note: `cancel` and `pause` both bind to Esc; arbitration (menu consumes `cancel` first) is deferred until menus exist.

## Required tests
- InputMap actions exist and are bound as above (tests/unit/test_input_map.gd).
- Movement math: camera-relative direction (verified against follow_camera.gd's forward convention), dead zone, accel/decel (tests/unit/test_movement_math.gd).
- InputDevice: device classification and change-signal emission, including no signal on repeat (tests/unit/test_input_device.gd).
- Interaction (Step 3): tests/unit/test_interaction_math.gd (nearest-target, cone/radius exclusion, hold-progress), test_input_glyphs.gd, test_object_loader.gd, test_action_list_menu.gd (focus wrap, cancel closes).

## Source refs
- docs/design/UGNAYAN_design_brief.md section 3A
- docs/design/UGNAYAN_prompt_sequence.md (input/movement prompt)
- docs/wiki/decisions/ADR-0010-input-bindings.md
