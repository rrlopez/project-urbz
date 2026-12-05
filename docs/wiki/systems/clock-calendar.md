# Spec card: clock-calendar

## Purpose
Game clock autoload: time of day, day counter/type, calendar season, and day/night lighting. Drives decay (needs), schedules, and season-gated content.

## Data files and schema sections
None identified — calendar seasons are fixed narrative periods (design brief section 5), not JSON content. OPEN: whether season dates should be data-driven (see open-questions.md).

## Rules and numbers
- Time of day: HH:MM, adjustable speed — pause, 1x, 2x, 4x (prompt sequence Step 4). `time_toggle` pauses/resumes; `time_slower`/`time_faster` step the speed preset (ADR-0010).
- Day counter, day of week, day type: weekday / weekend / payday.
- Calendar (one in-game year, tunable, design brief section 5): Jan-Mar arrival (dry season), Apr-May fiesta, Jun-Oct rainy/typhoon season, Oct-Nov election, then endgame loop.
- Day/night lighting: one sun/moon elevation model (sun arcs 0 -> sun_max_elevation_deg -> 0 from sunrise to sunset, east-to-west yaw; the same light is the moon at night, zero energy at the horizon hides the swap). Light color/energy, sky and ambient all blend by sun elevation (golden hour, twilight bands). Updated per frame from GameClock fractional time. Placeholder values, see open-questions.md.
- Debug panel (F1 toggle): jump time forward 1 hour or 1 day, force a day type.

## Interfaces
- Autoload: `GameClock` (scripts/core/game_clock.gd, `class_name GameClockAutoload` — mirrors the InputDeviceAutoload workaround since a class_name can't match its own autoload singleton name). Owns total_minutes/speed_index/paused/forced_day_type; accumulates real time into game minutes at 1 game-minute/real-second (1x; `resources/clock_tuning.tres` tunes pacing). Public API: `advance_minutes()`, `jump_hours()`, `jump_days()`, `force_day_type()`.
- Pure math: `scripts/core/clock_math.gd` (`ClockMath`, static) — format_hhmm, date_from_day, weekday, is_payday, day_type, season, is_rainy, next_speed/prev_speed, sun_elevation/moon_elevation/light_rotation_degrees/light_color/light_energy/sky_color/ambient_color/ambient_energy (float minutes).
- EventBus signals: `minute_changed`, `hour_changed`, `day_changed`, `day_type_changed`, `time_speed_changed`. hour/day signals fire only on crossings; a 1-day jump emits hour/day crossings plus one final minute_changed, not 1440 individual ticks.
- Lighting: `scripts/world/day_night_lighting.gd` drives the district scene's existing `DirectionalLight3D` (no new light node) every frame via `apply_time(GameClock.get_total_minutes_float())`. `scripts/world/environment_lighting.gd` (`EnvironmentLighting`) is its sibling for the scene's `WorldEnvironment`: sets `background_color`/`ambient_light_color`/`ambient_light_energy` on the shared `resources/world/district_environment.tres` Environment resource (reused via NodePath, same pattern as DayNightLighting's DirectionalLight3D reference).
- HUD: `scripts/ui/clock_hud.gd` + `scenes/ui/clock_hud.tscn`, top-right CanvasLayer, date/weekday/season/time/speed + 3 focusable speed buttons; all text via data/text/en.json keys.
- Debug panel: `scripts/ui/debug_panel.gd` + `scenes/ui/debug_panel.tscn`, toggled by new InputMap action `debug_panel_toggle` (F1 — distinct from Step 2's `debug_toggle`/F2 input-device overlay), debug-build only.
- Calendar/season defaults (placeholders, tune in playtest — see open-questions.md): day 1 = Monday Jan 1 07:00, 365-day year no leap; payday = 15th and last day of month, overrides weekend; seasons dry Jan-Mar, fiesta Apr-May, rainy Jun-Sep, election Oct-Nov, `season.late_year` Dec, Oct also `is_rainy()`.

## Required tests
- Time advances at each speed setting (including pause = no advance).
- Lighting changes with time of day.
- Debug jump (1 hour, 1 day) fires the correct signals.
- Day type and season compute correctly at calendar boundaries.
- tests/unit/test_clock_math.gd, test_clock_tuning.gd, test_game_clock.gd, test_day_night_lighting.gd, test_environment_lighting.gd, test_district_environment_wiring.gd, test_debug_panel.gd.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 4 (Clock, days and calendar)
- docs/design/UGNAYAN_design_brief.md section 5 (Calendar)
