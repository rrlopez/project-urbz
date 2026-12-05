# Plan: Step 20B — Mechanics Lab
Goal: debug-only tabbed overlay (Economy, People, Build, Activities, Needs/Clock, Save) plus a data-driven scenario runner. Needs/Clock and Save tabs fully working; the other four are "not implemented" placeholders. Spec: docs/wiki/mechanics-lab.md, prompt sequence Prompt 20B. Cards: needs.md, save-load.md, clock-calendar.md.

## New files
- scenes/ui/mechanics_lab.tscn + scripts/ui/mechanics_lab.gd (`MechanicsLab`, CanvasLayer): TabContainer, LabLog (RichTextLabel/Label in ScrollContainer), toggle and focus only. Instantiated only when `OS.is_debug_build()` (same gate as DebugPanel).
- scripts/ui/lab_needs_clock_tab.gd: one row per `Needs.need_ids()` (SpinBox/HSlider + Set button) and clock buttons reusing GameClock `jump_hours(1)`, `jump_days(1)`, `force_day_type(...)` (same calls as DebugPanel).
- scripts/ui/lab_save_tab.gd: Snapshot (`SaveManager.snapshot()`, shown as summary/stored in memory), Reload (`save_slot`/`load_slot` on a lab slot), labels for save `version` and migration result.
- scripts/ui/lab_placeholder_tab.gd: one focusable Label/Button with text key `lab.not_implemented` + planned step number from data.
- scripts/debug/lab_scenario_logic.gd (`LabScenarioLogic`, pure static): `run_scenario(scenario, ctx) -> Dictionary {id, passed, failures}`; evaluates asserts.
- scripts/debug/lab_scenario_runner.gd (node under MechanicsLab): loads `DataRegistry.get_entry("debug","lab_scenarios")`, applies setup via EffectRunner/Needs/GameClock, runs logic, emits result.
- data/debug/lab_scenarios.json (shape below; PENDING USER APPROVAL).
- tests/unit/test_mechanics_lab.gd, tests/unit/test_lab_scenario_logic.gd.

## Changed files
- project.godot: new InputMap action `debug_lab_toggle` (key TBD, see questions; plus a controller binding).
- scripts/core/event_bus.gd: `signal lab_scenario_result(scenario_id: String, passed: bool, detail: String)` so EventLog records it (EventLog only hooks EventBus signals).
- gameplay scene (where DebugPanel is added): add MechanicsLab with same debug gate.
- scripts/needs/needs_system.gd: only if needed, `set_value(need_id, v)` wrapper over `set_values` (check `set_values` partial-dict behavior first; prefer no change).
- scripts/save/save_logic.gd: expose migration result (e.g. `migrate` already returns dict; add `last_from_version`/report helper only if the lab cannot derive it by comparing input vs output `version`).
- data/text/en.json: `lab.*` keys (tab titles, buttons, PASS/FAIL, not_implemented).
- tools/validate_data.py: validate lab_scenarios.json shape (after approval).
- docs/design/UGNAYAN_data_templates.md: new section 24 (only after user approval).

## Proposed lab_scenarios.json shape (PENDING USER APPROVAL)
```json
{ "placeholder_tabs": { "economy": 22, "people": 23, "build": 26, "activities": 27 },
  "scenarios": [ { "id": "needs_set_and_clamp", "name_key": "lab.scn.needs_set_and_clamp",
    "requires_system": "needs",
    "setup": [ { "set_need": { "need": "hunger", "value": 150 } } ],
    "actions": [ { "jump_hours": 1 } ],
    "asserts": [ { "need_lte": { "need": "hunger", "value": 100 } } ] } ] }
```
setup/actions reuse the effect language (section 2) where an effect exists; lab-only verbs (`set_need`, `jump_hours`, `save_reload`) are listed in the new section. asserts reuse condition language (section 1) where possible. Scenarios whose `requires_system` is not implemented report SKIP, not FAIL. Sample set ships one passing and one deliberately failing scenario (to prove FAIL reporting); mechanics-lab.md scenarios 1-8 arrive with their steps.

## Proposed data_templates.md addition (PENDING USER APPROVAL)
"## 24. Mechanics Lab Scenarios (`/data/debug/lab_scenarios.json`) — debug only": fields above, list of lab-only verbs, PASS/FAIL/SKIP semantics, note that it is never loaded in release builds and supplements tests/.

## Order
1. InputMap action + EventBus signal + en.json keys. 2. MechanicsLab shell: TabContainer, six tabs, toggle, debug gate, focus. 3. Placeholder tab. 4. Needs/Clock tab. 5. Save tab. 6. LabScenarioLogic + tests. 7. Runner + log panel + sample JSON (after shape approval) + validator. 8. Data templates section (after approval). 9. `bash tools/check_all.sh`.

## Tests
- Shell: not instantiated when not debug (test the gate function); toggle shows/hides; first focus on tab bar; every Button/SpinBox `FOCUS_ALL`; `ui_left/right` (or tab actions) switches tabs.
- Needs/Clock: setting hunger to 30 via the row -> `Needs.get_value("hunger") == 30`; out-of-range clamps; jump hour advances `GameClock` by 60 min.
- Save: snapshot then change a need, reload -> value restored; version label equals current version; feeding a v-missing dict shows "migrated from 1" warning text.
- Scenario logic: passing scenario -> passed true; failing -> passed false with failure detail; unimplemented system -> SKIP; `lab_scenario_result` emitted and appears in `EventLog.get_entries()`.

## Godot APIs to verify (verify-api)
TabContainer focus/keyboard tab switching in 4.x (`tabs_visible`, `current_tab`, TabBar focus, `get_tab_bar()`); TabContainer `set_tab_title`; SpinBox `get_line_edit()` focus behaviour with controller; RichTextLabel `append_text`.

## Risks / open questions
- Toggle key for `debug_lab_toggle` not specified (F1/F2/F8 taken) — ask user; controller binding too.
- lab_scenarios.json shape and data_templates section 24 need user approval before data/validator work (step 7-8 blocked until then).
- "Reload" target: dedicated lab slot vs in-memory snapshot apply (`_apply_snapshot` is private) — ask.
- No save v2 exists yet (Step 21), so "migration result" can only show v1/no-op or missing-version default.
- Which scenarios ship first is OPEN in mechanics-lab.md; plan ships only needs/save samples.
- Should "set any need" bypass or respect Needs clamping/critical signals? Not specified.
