# Plan: Step 3 — Interactables, prompts and action lists
Goal: JSON-driven Interactable component; nearest-target detection, outline + device-glyph prompt, action list, timed actions with progress bar, auto-walk, hold-to-confirm; effects = console print.
Sources: prompt_sequence "Prompt 3"; systems/input-controls.md; data_templates section 11 "Interactable object" (schema lives under Needs heading, lines 582-593). No dedicated interactables card (input-controls covers it).

## Files
- data/objects/{fridge,bed,shower,tv,water_pump_poso}.json (new): `{id, name_key, actions:[{id, label_key, duration_min, needs?, requires?, risky?}]}`. Actions: eat, sleep, shower, watch_tv, fetch_water. `risky` is a NEW optional bool (D7). `needs` kept as data only, not applied.
- data/text/en.json (new): obj.* and act.* keys + prompt/ui keys (ui.hold_to_confirm, ui.cancel).
- tools/validate_data.py: add objects required-field check (id, name_key, actions[].id/label_key/duration_min) + label_key exists in en.json.
- scripts/data/object_loader.gd (new, class_name ObjectLoader, static): load data/objects/<id>.json + text lookup; pure parse/validate funcs. Minimal, replaced by DataRegistry in Step 7 (D1).
- scripts/interaction/interactable.gd + scenes/interaction/interactable.tscn (new): Area3D (collision layer "interactable"), exported `object_id`; holds parsed def; set_highlighted(bool) toggles outline. Data holder only.
- scripts/interaction/interaction_math.gd (new, class_name InteractionMath, static): pick_nearest(player_pos, facing, candidates, radius, fov_deg) -> index; is_far(dist, threshold); hold_progress(held_s, required_s).
- scripts/interaction/interaction_detector.gd (new): child of player; Area3D/sphere query each physics frame, uses InteractionMath, emits EventBus.interact_target_changed(target).
- scripts/interaction/action_runner.gd (new): runs one action: optional auto-walk, lock, timer, emit progress, print effect, unlock. Emits action_started/progress/finished.
- scripts/ui/input_glyphs.gd (new, class_name InputGlyphs, static): glyph_for(action, device) -> String text from InputMap events (D3).
- scripts/ui/interact_prompt.gd + scenes/ui/interact_prompt.tscn (new): Label3D/billboard over target "[E] Fridge"; refreshes on input_device_changed.
- scripts/ui/action_list_menu.gd + scenes/ui/action_list_menu.tscn (new): VBoxContainer of Buttons, focus neighbors wrap, grab_focus first, mouse hover/click, cancel closes; hold-to-confirm ProgressBar for risky.
- scripts/ui/action_progress_bar.gd + scenes/ui/action_progress_bar.tscn (new): ProgressBar listening to EventBus.
- scripts/player/player_controller.gd: add `input_locked` flag + move_toward_point(target) for auto-walk; no other changes.
- scripts/core/event_bus.gd: add signals below.
- resources/interaction_tuning.tres + scripts/resources/interaction_tuning.gd (new): radius, fov, far threshold, seconds_per_game_min, hold seconds (pattern from movement_tuning).
- scenes/districts/tabing_ilog_test.tscn: place 5 interactables, prompt, menu, progress bar.

## Signals / autoloads
EventBus: interact_target_changed(target: Node), action_list_requested(target: Node), action_started(object_id: String, action_id: String, duration_s: float), action_progress(ratio: float), action_finished(object_id: String, action_id: String). No new autoload. New InputMap actions: none (uses interact, cancel, move_up/down).

## Tasks (ordered)
1. InteractionMath + tests.
2. InputGlyphs + tests.
3. Object JSON + en.json + validator check; run python3 tools/validate_data.py.
4. ObjectLoader + tests.
5. Interactable scene + outline.
6. Detector on player; prompt.
7. Action list menu (focus, mouse, cancel arbitration: menu consumes cancel via set_input_as_handled).
8. ActionRunner + lock + progress bar; print `[effect] <object>.<action> needs=...`.
9. Auto-walk.
10. Hold-to-confirm.
11. Wire test scene; manual test per prompt; bash tools/check_all.sh.

## Tests
tests/unit/test_interaction_math.gd (nearest, behind-player excluded, out of radius, far threshold, hold progress); test_input_glyphs.gd (interact -> "E" keyboard, "A" controller); test_object_loader.gd (5 files parse, missing field errors, single vs multi action); test_action_list_menu.gd (focus wraps, first focused on open, cancel closes).

## Godot APIs to verify
Area3D get_overlapping_areas/collision layers; PhysicsShapeQueryParameters3D (alt); Label3D billboard + fixed_size; outline: BaseMaterial3D next_pass inverted-hull vs shader in Compatibility renderer; Control focus_neighbor_top/bottom, grab_focus, focus_entered on mouse_entered; Viewport.set_input_as_handled; InputEventKey.physical_keycode + OS.get_keycode_string / DisplayServer.keyboard_get_label_from_physical; JoyButton enum names; FileAccess.get_file_as_string + JSON.parse_string; Timer vs _process accumulation.

## Risks
- Schema has no `default` or `risky` field (D2, D7). `requires` needs ConditionEvaluator (not built).
- Outline in Compatibility renderer (web) may need shader approach; check toon spike.
- Esc is cancel+pause; menu must consume first.

## Resolved defaults (record in open-questions.md as resolved-with-default)
D1 Loading: minimal ObjectLoader for /data/objects only; DataRegistry stays Step 7.
D2 Default action = actions[0]; single action runs directly, 2+ opens list.
D3 Glyphs: text derived from InputMap at runtime (keyboard key label; controller "A/B/X/Y" generic names), no icons/table file.
D4 Detection radius 2.0 m, forward cone 120 deg, ties by distance.
D5 Auto-walk threshold 1.2 m: target within detection radius but beyond 1.2 m walks to 1.0 m from it; cancel/move input aborts.
D6 Duration: duration_min is game minutes; clock not built -> 0.25 real s per game min (sleep capped at 5 s placeholder) via tuning.
D7 Risky: optional `"risky": true` action field (extends template; flag for user); hold 1.0 s. None of the 5 placeholder objects is marked risky; the hold behavior itself is covered by a unit test instead.
D8 `requires` and `needs`/`social_chance`/`may_give` ignored this step (printed only).
D9 NPC targets: detector accepts any node in group "interactable_npc"; no NPCs exist yet.
D10 Player lock = input_locked flag, no animations (placeholder capsule).
