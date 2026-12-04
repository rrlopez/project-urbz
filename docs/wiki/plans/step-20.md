# Plan: Step 20 - Vertical slice polish and playtest pass

## Goal
Prompt 20: main menu, pause menu, short intro (arrival, first debt, finding the Kuwaderno), in-world tutorial (movement, interaction prompts, needs, Kuwaderno, routines), F8 bug-report dump (state + last 50 events), local route-choice log, known-issues checklist; plus a playtest script (markdown deliverable). Test: a friend plays main menu -> Barangay Meeting unaided.

## Files
- New: scenes/ui/main_menu.tscn + scripts/ui/main_menu.gd (New Game, Continue = latest of autosave/manual slots, Load -> reuse SaveMenu rows, Quit); set `run/main_scene` in project.godot.
- New: scenes/ui/pause_menu.tscn + scripts/ui/pause_menu.gd (Resume, Save/Load -> opens SaveMenu, Main Menu, Quit). Takes over `pause`; SaveMenu stops self-opening on `pause` and exposes `open()`.
- New: scripts/tutorial/tutorial_logic.gd (pure: next step given state) + scripts/tutorial/tutorial_director.gd (node in district scene) + scenes/ui/tutorial_prompt.tscn; data/tutorial/tutorial_steps.json (id, text_key, complete_on signal/condition, InputMap action for glyph).
- New: data/dialogue/intro_arrival.json (reuses lola_pacing first-debt choice effects), keys in data/text/en.json.
- New: scripts/debug/event_log.gd (autoload EventLog: ring buffer of last 50 EventBus emissions), scripts/debug/bug_report.gd (F8 -> user://bug_report_<unix_time>.txt), scripts/debug/route_log.gd (appends to user://route_log.jsonl).
- Change: project.godot (InputMap `bug_report` = F8, autoloads EventLog/RouteLog after SaveManager), save_menu.gd, game_state.gd only if a "kuwaderno found" flag gate is approved (see Open questions), kuwaderno.gd (respect gate), data_validator.gd + tools/validate_data.py (tutorial schema).
- New docs: docs/wiki/known-issues.md (checklist consolidated from status.md Known issues + open-questions.md unchecked items, no new items invented), docs/playtest-script.md.

## Schema sections
templates 1 (flag, quest conditions), 2 (set_flag, add_debt, start_quest), 5 (quest_node route_type), 15 (save shape, unchanged), dialogue section. Tutorial file has no template: needs a templates addition (user OK, design doc edit).

## Signals / autoloads
- EventBus new: `game_started_new()`, `tutorial_step_shown(id)`, `tutorial_step_completed(id)`, `main_menu_requested()`.
- EventLog connects to every EventBus signal via `get_signal_list()` + generic handler (verify varargs approach).
- RouteLog listens to `quest_state_changed`: when a node with `route_type` becomes active/completed, append `{day, time, web, node, route_type, state}`. Local file only, no network.

## Ordered tasks
1. EventLog ring buffer (pure append/trim logic + autoload); unit test 50-cap and order.
2. BugReport: `build_report(state_dict, events) -> String` pure; F8 handler writes GameState.to_save()-style snapshot (reuse SaveManager._build_snapshot via new public `snapshot()`) + events; test text contents.
3. RouteLog: pure `entry_for(node, state, clock)`; autoload appends JSON lines; test.
4. PauseMenu + SaveMenu `open()` refactor (focus chain pattern from save_menu.gd/debug_panel.gd; cancel closes; clock paused while open); test focus wrap + Esc arbitration.
5. MainMenu: New Game -> GameState.reset(), clock reset, load district scene, emit game_started_new; Continue/Load -> change scene then SaveManager.load_slot (order verified); test button enable state from has_slot.
6. Intro: on game_started_new, play intro_arrival dialogue (arrival lines, Lola Pacing first debt via existing effects, Kuwaderno found -> set_flag), start arrival_first_week.
7. Tutorial: steps data + TutorialLogic + director; prompts show text_key + glyph via InputGlyphs near player/HUD; completes on move input, interact_target_changed/action_finished, need_changed/HUD focus, kuwaderno_opened, npc_block_changed or clock hour. Store completed ids in GameState (save key: needs section 15 addition).
8. known-issues.md + playtest script (outline below); update status/index.

## Tests
test_event_log, test_bug_report, test_route_log, test_pause_menu, test_main_menu, test_tutorial_logic, test_intro_flow (debt + flag + quest started), validator tutorial cases. `bash tools/check_all.sh` passes.

## Godot APIs to verify
`get_tree().change_scene_to_file` + autoload state across scene change; `Object.get_signal_list`/connecting to signals of varying arity (Callable.bind/unbind or per-arity lambdas); `Time.get_unix_time_from_system`/`Time.get_datetime_string_from_system`; `FileAccess.READ_WRITE` + `seek_end` for append; `OS.get_user_data_dir` (show path to tester); `get_tree().quit()`; process_mode for menus while clock paused.

## Playtest script outline
Tell testers: goal-free, play to the Barangay Meeting, think aloud, F8 on anything odd. Watch: stuck points, ignored prompts, needs crises, Kuwaderno use, route picked, time-to-meeting. 8 questions: what was the city about; what confused you; which route and why; did needs feel fair; did the Kuwaderno help; funniest moment; any moment that felt off/stereotyped; would you keep playing.

## Open questions (to log in open-questions.md; not decided here)
1. Intro content: no "arrival" or "finding the Kuwaderno" dialogue/text exists; Lola Pacing's first debt exists (lola_pacing_intro.json). Who writes the arrival/discovery lines, and where is the Kuwaderno found?
2. Should the Kuwaderno be locked until found (new flag gate), or always available?
3. Tutorial data file has no template in data_templates.md; approve a schema addition? Persist completed tutorial steps in save (section 15 addition)?
4. Main menu: which slot is "Continue" (newest of autosave vs manual by timestamp?); confirm-before-overwrite on Save?
5. Main scene: confirm tabing_ilog_test.tscn as the gameplay scene loaded by New Game.
6. Route log: log on node start, completion, or both? File rotation/size cap?
7. Bug report: include full save snapshot or summary only? Can tutorial be skipped/disabled from menu?
