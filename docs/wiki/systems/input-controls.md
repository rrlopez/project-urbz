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
- Autoload: `InputDevice` (stub, Phase 2) — TBD: glyph lookup, device-change signal.
- Signal: TBD (device changed, interactable highlighted).
- Functions: TBD.

## Required tests
- InputMap actions exist and are bound as above (setup script test).
- TBD: interactable-detection radius test; focus-navigation test per menu once built.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 3A
- docs/design/UGNAYAN_prompt_sequence.md (input/movement prompt)
- docs/wiki/decisions/ADR-0010-input-bindings.md
