# Mechanics Lab

Debug-only scene/overlay for exercising the addendum mechanics (docs/design/UGNAYAN_mechanics_addendum.md) without playing through the story. Stripped from release builds (debug-build check, same as existing F-key tools). Opened with a debug InputMap action; every tab focus-navigable (keyboard and controller).

## Tabs
- **Economy:** set pesos, give/remove items, force shop restock, trigger rent day, run a haggle check with a chosen seed.
- **People:** pick an NPC; set relationship, show tier, run each social action, reset `actions_today`, advance idle days to test decay.
- **Build:** grant rooms, give furniture, toggle validity overlay (bounds, door clearance, path check), show instance ids.
- **Activities:** list activities, start one ignoring requirements, show last summary.
- **Needs/Clock:** reuse existing debug clock jump; set any need.
- **Save:** snapshot, reload, show save version and migration result.

## Self-test scenarios
Each scenario is data-driven (`data/debug/lab_scenarios.json`, shape OPEN), sets up state, runs actions, and asserts results, printing PASS/FAIL to the lab log and `EventLog`.
1. Buy/haggle/reload determinism.
2. Rent debt on day 1, paid, not duplicated on reload.
3. Social diminishing returns and day reset.
4. Gift liked/disliked/neutral.
5. Furniture invalid placements (bounds, overlap, door, blocked path).
6. Sell refund 50 percent and undo.
7. Comfort-scaled sleep.
8. Save v1 -> v2 migration.

Scenarios supplement, never replace, unit tests in `tests/`. Which scenarios ship first: OPEN.
