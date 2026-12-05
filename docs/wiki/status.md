# Status

## Current step
Step 20B (Mechanics Lab) done and committed. Next: Step 21
(stats/skills/perks, save v2).

## Last completed
Step 20B: Mechanics Lab debug overlay. `MechanicsLab` (CanvasLayer, F4 toggle,
debug builds only) added to `tabing_ilog_test.gd`. Six focus-navigable tabs:
Economy (step 22), People (23), Build (26), Activities (27) show "not
implemented" placeholders; **Needs/Clock** tab sets any need by id via SpinBox
(respects clamping) and reuses all existing clock-jump/force-day-type controls;
**Save** tab snapshots/reloads via a dedicated lab slot (99), shows save
version and migration result. Data-driven scenario runner
(`data/debug/lab_scenarios.json`, data_templates.md section 24): two sample
scenarios — `needs_set_and_clamp` (PASS) and `needs_set_fail_demo` (FAIL demo)
— prove both outcomes; unimplemented systems report SKIP. Results go to the lab
log panel and `EventLog` via new `EventBus.lab_scenario_result` signal.
`bash tools/check_all.sh` passes (all tests pass).

## Also completed (polish, not a numbered prompt-sequence step)
Step 21A (camera occlusion) + lighting passes — see git log for detail.

## Next
Step 21: stats/skills/perks, save v2. Then: 22 (economy/inventory, save v3),
23 (relationships), 24 (jobs/careers), 25 (chunk streaming + player_room
cutaway, on a branch), 26 (build mode), 27 (mini-activities), 28
(collectibles/cultural refs/photo mode). Also open: playtesting/tuning the
placeholders listed in docs/wiki/known-issues.md.

## Known issues

See docs/wiki/known-issues.md.

## Blocked

None.

## Open design decisions pending
See docs/wiki/open-questions.md (camera tuning, placeholder defaults Steps 2-9,
Steps 10-18 items — all to tune/decide in playtest or with the user).
