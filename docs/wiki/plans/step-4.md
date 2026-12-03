# Plan: Step 4 — Clock, days and calendar
Goal: GameClock autoload (HH:MM, pause/1x/2x/4x), day counter/weekday/day type, season by date, sun rotation+color, EventBus time signals, small HUD, F1 debug panel (jump 1h/1d, force day type).
Sources: prompt_sequence "Prompt 4"; systems/clock-calendar.md; design_brief section 5 (Calendar line), section 6 jobs ("Payday events matter", no rule). No data template for clock (card: none).

## Files
- scripts/core/clock_math.gd (new, class_name ClockMath, static, pure): format_hhmm(minute_of_day); date_from_day(day_index, start_month, start_day) -> {month, day}; weekday(day_index); day_type(day_index, forced); season(month, day); next_speed/prev_speed(index); sun_angle(minute); sun_color(minute); sun_energy(minute).
- scripts/core/game_clock.gd (new autoload `GameClock`): holds total_minutes, speed_index, paused, forced_day_type; _process accumulates real time -> game minutes; emits signals; handles time_toggle/time_slower/time_faster via _unhandled_input; advance_minutes(n), jump_hours(n), jump_days(n), force_day_type(type|""). Time state only.
- scripts/resources/clock_tuning.gd + resources/clock_tuning.tres (new): game_minutes_per_real_second (D1), speed presets [0,1,2,4], start month/day/hour (D3), weekday of day 1, payday days (D4), sun keyframes (D6), max catch-up minutes per frame.
- scripts/world/day_night_lighting.gd (new): node in district scene; exported NodePath to existing DirectionalLight3D (+ optional WorldEnvironment ambient); on EventBus.minute_changed sets rotation_degrees.x, light_color, light_energy from ClockMath. Lighting only.
- scripts/ui/clock_hud.gd + scenes/ui/clock_hud.tscn (new): CanvasLayer, top-right PanelContainer: date line ("Day 3 · Mon · Jan 3 · Dry season"), time "07:42", speed label + three focusable Buttons (pause/slower/faster) calling GameClock; Text via data/text/en.json keys.
- scripts/ui/debug_panel.gd + scenes/ui/debug_panel.tscn (new): CanvasLayer hidden by default, toggled by new `debug_panel_toggle` action; Buttons +1 hour, +1 day, OptionButton/Buttons for force weekday/weekend/payday/clear; focus-navigable, grab_focus on open.
- scripts/core/event_bus.gd: add signals below.
- project.godot: register GameClock autoload; add new InputMap action `debug_panel_toggle` bound to F1. `debug_toggle` (F2) is NOT touched — it already drives the Step 2 input debug overlay and must keep working (D8).
- data/text/en.json: ui.clock.*, day.*, month.*, season.*, daytype.*, debug.* keys.
- scenes/districts/tabing_ilog_test.tscn: add DayNightLighting node pointing at existing DirectionalLight3D/WorldEnvironment; instance ClockHud and DebugPanel.
- scripts/interaction/action_runner.gd: NO change (D9).

## Signals / autoloads
EventBus: minute_changed(total_minutes: int), hour_changed(hour: int), day_changed(day_index: int), day_type_changed(day_type: String), time_speed_changed(speed_index: int, paused: bool) (needed by HUD; small addition, flag). New autoload GameClock (after EventBus). New InputMap action: `debug_panel_toggle` (F1). `debug_toggle` (F2, Step 2) is unchanged.

## Tasks (ordered)
1. ClockMath + tests (format, date rollover, weekday, season boundaries, day type, speed stepping, sun curve).
2. ClockTuning resource.
3. GameClock autoload + signals; multi-minute frames emit each minute_changed, hour/day only on crossing.
4. Speed actions (time_toggle, time_slower, time_faster); pause = no advance.
5. DayNightLighting wired to existing light.
6. ClockHud + en.json keys.
7. DebugPanel + new F1 `debug_panel_toggle` action; jumps go through advance path so signals fire.
8. Wire test scene; manual test per prompt; bash tools/check_all.sh.

## Tests
tests/unit/test_clock_math.gd; test_game_clock.gd (advance at 0/1/2/4x via simulated delta, toggle/slower/faster clamp, jump_hours/jump_days emit hour_changed/day_changed via watch_signals, force_day_type emits day_type_changed once); test_day_night_lighting.gd (noon vs midnight angle/color differ); test_debug_panel.gd (hidden by default, toggle shows, first button focused).

## Godot APIs to verify
Node._process delta with get_tree().paused (clock must ignore Godot pause? see Q); process_mode; DirectionalLight3D light_color/light_energy/rotation_degrees; Environment ambient_light_color in Compatibility renderer; Color.lerp; GUT watch_signals/assert_signal_emit_count; KEY_F1 value for physical_keycode; Input.is_action_just_pressed vs _unhandled_input event.is_action_pressed; OptionButton focus.

## Risks
- Season ranges overlap in Oct (Jun-Oct rainy and Oct-Nov election) and Dec unassigned (D5).
- Space is time_toggle; ensure no conflict with interact/menus (menus consume input first).
- Large jumps (1 day = 1440 minute signals) may be slow; D7.
- ActionRunner uses its own seconds_per_game_min; not tied to clock yet (D9).

## Open questions
- Should the game clock stop during Godot tree pause / menus? Default: GameClock process_mode PAUSABLE.
- time_speed_changed signal not in spec list; added for HUD.

## Resolved defaults (record in open-questions.md as resolved-with-default)
D1 1x = 1 game minute per real second (24 min real day); 2x/4x multiply. In tuning.
D2 Speed presets [pause,1x,2x,4x]; slower/faster step 1x..4x and clamp; toggle pauses/resumes to last speed; start at 1x.
D3 Start: day 1 = Jan 1, 07:00, Monday; 365-day year, no leap; wraps after Dec 31.
D4 Payday = 15th and last day of month (PH semi-monthly custom); payday overrides weekend; Sat/Sun weekend. Forced type lasts until midnight. Job system may replace later.
D5 Seasons: dry Jan 1-Mar 31, fiesta Apr 1-May 31, rainy Jun 1-Sep 30, election Oct 1-Nov 30, endgame/"holiday" Dec 1-31 (ID `season.late_year`). Oct split chosen; rainy flag also true for Oct (typhoon window) as separate is_rainy().
D6 Sun: angle -90 deg at 06:00 rising to overhead 12:00, set 18:00; night 18:30-05:30 dim blue (energy 0.15); dawn/dusk warm orange; day white energy 1.0. Keyframes in tuning.
D7 Jumps: +1h emits each minute; +1d emits hour/day changes and a single final minute_changed (skip per-minute spam).
D8 New InputMap action `debug_panel_toggle` bound to F1 per prompt (distinct from Step 2's `debug_toggle`/F2 input-device overlay, left untouched); debug panel only in debug builds (OS.is_debug_build()).
D9 ActionRunner durations not linked to clock this step.
D10 HUD top-right, text only, no icons.
