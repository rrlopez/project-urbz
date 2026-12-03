# Changelog
- bootstrap phase 1
- bootstrap phase 2: Godot 4.7.stable project, InputMap, autoload stubs, GUT test framework, verified commands
- step 1: tabing_ilog_test district scene, orthographic FollowCamera (fixed 45-degree, smooth follow, zoom clamp, no panning), placeholder capsule player, GUT camera tests
- step 2: camera-relative CharacterBody3D player movement (walk/run, gravity, soft wall slide), InputDevice autoload (keyboard/controller detection), F2 debug overlay, GUT movement/input tests
- step 3: JSON-driven Interactable component (fridge/bed/shower/tv/water pump), nearest-target detection + outline + device-glyph prompt, navigable action list menu, timed actions with progress bar and hold-to-confirm, console-print effects, GUT interaction tests
- step 4: GameClock autoload (time/speed, day/weekday/day type, season by date), day/night lighting on the existing sun, EventBus time signals, ClockHud, F1 debug panel (distinct from Step 2's F2 overlay), GUT clock tests
- step 5: Needs autoload (hunger/energy/hygiene/fun/social/peace) decaying hourly off GameClock, ActionRunner wired to apply real need deltas on action finish, top-left NeedsHud with critical warnings, energy-critical walk/run speed consequence, GUT needs tests
- step 6: ConditionEvaluator and EffectRunner autoloads, GameState filled in (flags/trust/influence/factions/city/inventory/clues/seeded rolls), CheckMath, stub behavior for not-yet-built systems, demo scene with 20+ PASS/FAIL cases, GUT tests
- step 7: DataRegistry autoload loading all /data JSON into type/ID dictionaries, debug-only DataValidator (required fields, duplicate IDs, dangling refs), sample item/location data files, tools/validate_data.py extended to match, GUT tests
