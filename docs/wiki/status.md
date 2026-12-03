# Status

## Current step
Prompt sequence Step 4 done (clock, days and calendar).

## Last completed
Step 4: GameClock autoload (time HH:MM, pause/1x/2x/4x via time_toggle/time_slower/time_faster), day counter/weekday/day type (weekday/weekend/payday), season by calendar date, day/night lighting driving the existing DirectionalLight3D, EventBus signals (minute/hour/day/day_type/time_speed_changed), top-right ClockHud, F1 DebugPanel (jump 1h/1d, force day type) on a new distinct `debug_panel_toggle` action (Step 2's `debug_toggle`/F2 overlay left untouched). GUT tests for clock math, clock advancement/signals, lighting, debug panel. check_all.sh passes (103/103 tests). Reviewer found no blocking issues; added `build/` to .gitignore per its one actionable note.

## Next
Prompt 5: Needs system (six needs: hunger/energy/hygiene/fun/social/peace, decay per game hour, HUD bars, critical-state warnings/consequences, hook up Step 3's placeholder object actions to change needs).

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md: camera tuning, whether tabing_ilog_test becomes the main scene, and placeholder defaults from Steps 2-4 (input tuning, interaction detection/auto-walk/duration scaling, the additive `risky` data-template field flagged for user confirmation, clock pacing/calendar start/payday rule/season boundaries/sun keyframes) — all placeholders to tune in playtest.
