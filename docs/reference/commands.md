# Verified commands

Record only commands that were actually run and confirmed to work. Run from repo root. Godot binary: `./Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe` (the folder name matches a Windows .exe filename, with the real console binary and GUI binary nested inside it; this folder is gitignored).

- Version: `GODOT --version` -> `4.7.stable.official.5b4e0cb0f` (Godot 4.7.stable).
- Open/run headless (no main scene yet, confirms project.godot parses): `GODOT --headless --path . --quit` (requires a main scene to fully run; currently errors "no main scene defined" once parsing succeeds, which is expected until a scene exists).
- First-run import (required once after creating/moving the project, or after adding new assets/addons before a syntax check or test run will see new global classes): `GODOT --headless --import`
- Syntax check a single script (exit 0 clean, exit 1 + "Parse Error" on bad syntax): `GODOT --headless --path . --check-only -s res://path/to/file.gd`
- Syntax check all project scripts: `bash tools/check_gd.sh`
- Post-edit hook regression test (path conversion for Windows absolute paths): `python3 tools/test_post_edit_check.py`
- Test framework: GUT v9.7.1 (`addons/gut/`, enabled via `project.godot` `[editor_plugins]`). Run all tests under tests/unit: `GODOT --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` (exit 0 = all passed, exit 1 = a test failed).
- Headless-run a scene to check it loads without errors (pass the scene path as a positional argument, project's main scene is unaffected): `GODOT --headless --path . res://path/to/scene.tscn --quit` (exit 0 + no parse/shader errors in output = clean load). Add `--rendering-driver opengl3` to force the Compatibility renderer backend for the check. Confirmed working 2026-12-03 on `res://scenes/spikes/toon_spike.tscn`.
- Web export (documented, not yet run here — export templates for 4.7.stable are not installed locally, checked 2026-12-03): `GODOT --headless --export-release "Web" <output_dir>/index.html` (preset name `"Web"`, output path must include the filename, target directory must exist). Source: docs/reference/godot-api-notes.md 2026-12-03 entry. Manual steps to enable it: open the project in the Godot editor, Editor menu > Manage Export Templates > Download and Install (for 4.7.stable), then Project > Export > Add... > Web to create the preset (this also writes the preset into `export_presets.cfg`, whose exact key layout is otherwise undocumented).

TEST_COMMAND: ./Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit

Where `GODOT` above is the literal path `./Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe` (shortened for readability elsewhere in this file).
