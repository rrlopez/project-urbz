# Plan: Step 5 — Needs system
Goal: six needs from /data/rules/needs.json, hourly decay via GameClock, HUD bars, actions apply `needs` deltas, critical warning, one consequence (energy critical -> slower walking).
Sources: prompt_sequence "Prompt 5"; systems/needs.md; data_templates section 11 (needs, object actions), section 10 item `need_delta` example. Objects already carry `needs` arrays (fridge hunger+30, bed energy+80, shower hygiene+40, tv fun+20, poso hygiene+5): no object data change needed.

## Files
- data/rules/needs.json (new): exact card values (hunger 70/4/15, energy 80/3/10, hygiene 75/2/15, fun 60/2/10, social 60/2/10, peace 70/1/20 + drivers). Run tools/validate_data.py; extend it to check needs.json shape (ids unique snake_case, start/critical in 0..100, decay >= 0) if it has a rules hook.
- scripts/needs/needs_math.gd (new, class_name NeedsMath, static, pure): clamp_value(v) 0..100; apply_decay(values, defs, hours) -> Dictionary; apply_delta(values, need_id, amount) -> Dictionary; is_critical(value, critical) -> bool; effect_to_delta(entry) normalizes both `{need, amount}` (object action) and `{need_delta:{need, amount}}` (effect language) to {need, amount}.
- scripts/needs/needs_system.gd (new autoload `Needs`): loads needs.json at _ready (FileAccess + JSON; DataRegistry not built yet, D1); holds runtime values; on EventBus.hour_changed applies decay for 1 hour; on EventBus.need_delta_requested applies delta; get_value(id), get_critical(id), is_critical(id), need_ids(). Emits need_changed / need_critical_changed. State only.
- scripts/needs/need_consequences.gd (new, node child of player): listens need_critical_changed; when energy critical sets PlayerController.speed_multiplier from tuning (D3). Consequence only.
- scripts/resources/needs_tuning.gd + resources/needs_tuning.tres (new): energy_critical_speed_multiplier 0.6, warning blink period 0.5 s.
- scripts/player/player_controller.gd: add `speed_multiplier: float = 1.0` applied to walk/run speed (and auto-walk). Minimal change.
- scripts/interaction/action_runner.gd: replace `needs` part of _print_effect: on _finish_action iterate action["needs"], NeedsMath.effect_to_delta, emit EventBus.need_delta_requested(need, amount). Keep printing requires/social_chance/may_give (still unimplemented). Locking, auto-walk, progress, cancel unchanged; cancel applies no deltas.
- scripts/ui/needs_hud.gd + scenes/ui/needs_hud.tscn (new): CanvasLayer, top-left VBox of six rows (Label + ProgressBar 0..100), built from Needs.need_ids(); updates on need_changed; critical row tinted red + blinking label (D4). Not focusable (display only).
- scripts/core/event_bus.gd: new signals below.
- project.godot: register `Needs` autoload after EventBus and GameClock.
- data/text/en.json: need.hunger ... need.peace, ui.needs.critical keys.
- scenes/districts/tabing_ilog_test.tscn: instance NeedsHud; add NeedConsequences under player.

## Signals / autoloads
EventBus: need_changed(need_id: String, value: float), need_critical_changed(need_id: String, is_critical: bool), need_delta_requested(need_id: String, amount: float). New autoload `Needs`. No new InputMap actions.

## Tasks (ordered)
1. needs.json + validator check; run validate_data.py.
2. NeedsMath + tests.
3. Needs autoload + signals; decay on hour_changed (jump_days also emits hour_changed per D7 of step 4 -> verify hour count).
4. ActionRunner wiring to need_delta_requested.
5. speed_multiplier on PlayerController + NeedConsequences + NeedsTuning.
6. NeedsHud + en.json keys; wire test scene.
7. Manual test per prompt (bars fall, actions refill, critical warning + slow walk via debug +1h/+1d); bash tools/check_all.sh.

## Tests
tests/unit/test_needs_math.gd (decay per need at its rate, clamp 0/100, delta, critical edge, effect_to_delta both shapes); test_needs_system.gd (loads 6 needs with start values; hour_changed decays each by decay_per_hour; need_delta_requested refills correct need; need_critical_changed emitted once on crossing, again on recovery); test_action_runner_needs.gd (finished action emits need_delta_requested per entry; cancel emits none); test_need_consequences.gd (energy critical -> multiplier 0.6, recover -> 1.0; other needs critical -> 1.0); test_needs_hud.gd (6 rows, value updates, critical flag styles row).

## Godot APIs to verify
FileAccess.get_file_as_string, JSON.parse_string return types; ProgressBar min/max/value, show_percentage; Control.modulate / add_theme_color_override on Label; Tween loops for blink (or Timer); autoload order in project.godot; GUT watch_signals with typed args.

## Risks
- Step 4 D7: +1 day jump emits hour_changed 24x? If it emits fewer, decay undercounts; verify and, if needed, compute hours from day_changed delta.
- Sleep (+80 energy over 480 game min) while clock runs: action duration not tied to clock (Step 4 D9), so decay during sleep is small/inconsistent.
- `critical` meaning "value <= critical" vs "<" (D5).

## Resolved defaults (record in open-questions.md as resolved-with-default)
D1 Needs autoload reads needs.json directly; migrates to DataRegistry when that exists.
D2 Decay applied in whole-hour steps on hour_changed (no per-minute interpolation). Values float, clamped 0..100.
D3 Only consequence: energy critical -> walk/run speed x0.6 (tuning). Other five needs: warning only; per-need consequences stay OPEN.
D4 HUD top-left, six labeled bars; critical = red bar + blinking label. No icons.
D5 Critical when value <= critical threshold.
D6 Peace decays at base rate only; drivers (open_debts, active_timers, being_followed) parsed but unused until those systems exist.
D7 Runtime state only; resets on launch (no save system yet).
D8 Deltas applied once at action finish (not gradually); cancelled actions give nothing.
D9 Item `effects_on_use` not wired (no inventory yet); NeedsMath accepts the `need_delta` shape for later.
