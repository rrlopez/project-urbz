# Status

## Current step
Prompt sequence Step 2 done (player movement and InputMap).

## Last completed
Step 2: camera-relative CharacterBody3D player movement (movement_math.gd pure math, player_controller.gd), walk/run speeds from resources/movement_tuning.tres (placeholders: 3.5/6.0, accel 20.0/decel 25.0), gravity + move_and_slide soft wall/prop slide. InputDevice autoload (scripts/core/input_device.gd) detects keyboard/mouse vs controller via EventBus.input_device_changed, 0.2 dead zone/switch threshold. New InputMap actions: debug_toggle (F2), tab_previous (Q/LB), tab_next (R/RB); existing actions audited against input-controls.md, unchanged. F2 debug overlay (device + active actions), debug-build only. GUT tests for movement math, InputMap, InputDevice. check_all.sh passes (29/29 tests). Reviewer caught and fixed a camera-forward sign inversion in movement_math.gd before closing the step.

## Next
Prompt 3: Interactables, prompts and action lists (Interactable component driven by /data/objects/ JSON, nearest-interactable detection/highlight, action list menu, progress-bar actions, auto-walk, hold-to-confirm).

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: camera pitch/yaw/zoom/follow-speed tuning, whether camera tuning moves to a /data config file, whether tabing_ilog_test becomes the main scene. Step 2 tuning/binding questions (movement tuning file, debug toggle, dead zone, tab actions, Esc cancel/pause conflict) are resolved there with placeholder defaults to tune in playtest.
