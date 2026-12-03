# ADR-0010: Time and zoom input bindings

## Context
Design brief section 3A listed more keyboard/controller bindings for time control and zoom than the Phase 2 InputMap actions could hold: separate 1/2/3 speed-preset keys overlapped with the quick-use/switch-tab row's "(also 1-4)" note and with dialogue-choice number keys, and time control only had a single `time_toggle` action. Tracked as an open question since Phase 2.

## Decision
- Time: `time_toggle` (Space / D-pad up) pauses and resumes. New `time_slower` (- / D-pad left) and `time_faster` (= / D-pad right) step the speed preset.
- Number keys 1-4 are reserved for dialogue choices only, while a dialogue is open. They are not bound to time speed or to quick-use/switch-tab.
- Quick-use/switch-tab stays Q/R (keyboard) and the bumpers (controller), with no number-key alternate.
- Zoom stays as Phase 2 bound it: mouse wheel and Z/X on keyboard, right stick up/down on controller.

## Consequences
Added `time_slower` and `time_faster` to `project.godot`'s InputMap via `tools/godot/setup_input_map.gd`; `time_toggle`'s controller binding moved from D-pad left to D-pad up to free D-pad left/right for speed stepping. Design brief section 3A's input table and dialogue-choice note updated to match. Any future speed-preset or quick-use UI work should read speed from `time_slower`/`time_faster`, not from numbered actions.
