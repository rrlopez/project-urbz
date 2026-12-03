# Spec card: clock-calendar

## Purpose
Game clock autoload: time of day, day counter/type, calendar season, and day/night lighting. Drives decay (needs), schedules, and season-gated content.

## Data files and schema sections
None identified — calendar seasons are fixed narrative periods (design brief section 5), not JSON content. OPEN: whether season dates should be data-driven (see open-questions.md).

## Rules and numbers
- Time of day: HH:MM, adjustable speed — pause, 1x, 2x, 4x (prompt sequence Step 4). `time_toggle` pauses/resumes; `time_slower`/`time_faster` step the speed preset (ADR-0010).
- Day counter, day of week, day type: weekday / weekend / payday.
- Calendar (one in-game year, tunable, design brief section 5): Jan-Mar arrival (dry season), Apr-May fiesta, Jun-Oct rainy/typhoon season, Oct-Nov election, then endgame loop.
- Day/night lighting: simple sun rotation and color change tied to time of day.
- Debug panel (F1 toggle): jump time forward 1 hour or 1 day, force a day type.

## Interfaces
- Autoload: `GameClock` (TBD — not yet created; Phase 2 only stubbed EventBus, GameState, InputDevice).
- EventBus signals: `minute_changed`, `hour_changed`, `day_changed`, `day_type_changed`.
- HUD: shows date, time, speed controls (TBD element names).
- Functions: TBD.

## Required tests
- Time advances at each speed setting (including pause = no advance).
- Lighting changes with time of day.
- Debug jump (1 hour, 1 day) fires the correct signals.
- Day type and season compute correctly at calendar boundaries.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 4 (Clock, days and calendar)
- docs/design/UGNAYAN_design_brief.md section 5 (Calendar)
