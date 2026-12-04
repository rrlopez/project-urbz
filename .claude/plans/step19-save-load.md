# Step 19 plan: Save and load
**Goal:** Implement save/load using data-templates section 15 (+18.9). It covers 3 slots, autosave on `day_changed`, a version field with a migration hook, seeded-RNG restore, and a basic focus-navigable menu. After a load, NPC schedules, positions and quest states must resume correctly.
**Spec/data:** docs/wiki/systems/save-load.md; data_templates.md section 15, section 18.9, section 16.6. No /data JSON changes. Saves are player state written to `user://`.

## Files
- New: `scripts/save/save_logic.gd` (class `SaveLogic`, pure static: `build(snapshot)->Dictionary`, `migrate(data)->Dictionary`, `slot_path(slot)->String`).
- New: `scripts/save/save_manager.gd` (autoload `SaveManager`, registered after GameState/QuestRunner/EventRunner in project.godot).
- New: `scenes/ui/save_menu.tscn` + `scripts/ui/save_menu.gd`.
- Edit: `scripts/core/event_bus.gd` (add `game_saved(slot:int)` and `game_loaded(slot:int)`), `scripts/core/game_state.gd` (add `to_save()`/`from_save(d)` plus a `_next_debt_number` accessor), `scripts/core/game_clock.gd` (add `set_total_minutes(n)` with no per-minute emits), `scripts/needs/needs_system.gd` (add `set_values(d)` that emits `need_changed`), `scripts/npc/npc_director.gd` (add a `game_loaded` handler for a full resync), `project.godot`, `docs/wiki/systems/save-load.md` (the Interfaces section).

## Save JSON (version 1: this is the first save ever written, so there is nothing to migrate yet)
The section 15 keys are kept exactly:
- `version`
- `clock{day,time,season,day_type}` plus `total_minutes`, `forced_day_type`
- `player{name,trait,needs,inventory,trust,influence,pesos}` plus `position`
- `factions`, `city`, `flags`
- `quests` (from `quest_states`)
- `npcs.<id>{state,location,traits,relationship,memories,active_overrides}`
- `spawned_npcs`
- `kuwaderno{debts,promises,clues,pinned_connections,next_debt_number}`
- `timers` (from `quest_timers`)
- `rumors`

Extra top-level keys, listed as open questions:
- `rng{seed,roll_counter}`
- `unlocked_services`, `events_fired`
- `quest_progress`, `side_quest_ripples_fired`
- `npc_extra.<id>{until_flag,return_effects,home_override}`
- `world_rules_fired`, `life_events_fired`, `vacancy_days`, `filled_vacancies`

Field rules:
- `flags`: written as an array of the true ids. On load, rebuild it as a dict with each id set to true.
- `npcs.location`: write-only, taken from NpcDirector's current block. On load it is recomputed by the resolver, never restored.
- Section 18.9 (`stats` / `skills` / `jobs` / `perks` / `titles` / `check_log` / `growth_points`): no GameState fields exist for these yet, so the plan does not write them. This is an open question.

Migration: `SaveLogic.migrate(data)` loops `while version < CURRENT_VERSION` through a step table. The table is empty for v1. A missing `version` gets a warning and is treated as 1. A version above the current one is rejected.

## Restore vs recompute
- **Restored directly:** every GameState field, `GameClock.total_minutes`/`forced_day_type`, `Needs.values`, player position.
- **Recomputed:** NpcDirector schedule blocks, NPC spawn set and positions, the day type cache (`_last_day_type`), and need critical states. Fired-event and rule guards come from the restored arrays.
- **Load order:**
  1. `GameState.reset()`
  2. `from_save`
  3. clock set
  4. needs set
  5. emit `game_loaded`
  6. NpcDirector despawns everything, spawns active NPCs under `_root`, then runs `_update_npc(id, true)` (snap).
  7. HUDs refresh from existing change signals (trust/influence/city emits) or from `game_loaded`.

## Ordered tasks
1. Verify the APIs listed below and record them in docs/reference/godot-api-notes.md.
2. Write the `SaveLogic` pure build/migrate/round-trip functions and their unit tests.
3. Add `GameState.to_save`/`from_save`. Test that a round-trip deep-equals the original.
4. Add `GameClock.set_total_minutes` and `Needs.set_values`, each with tests.
5. Add `SaveManager`:
   - `save_slot(slot:int)->bool` writes JSON to `user://save_slot_%d.json`. Use `user://` in tests or override the path.
   - `load_slot(slot)->bool`
   - `slot_info(slot)->Dictionary` returns day/time, or `{}` if the slot is empty.
   - `has_slot(slot)`
   - `SLOT_COUNT := 3`
6. Autosave: `day_changed` triggers `save_slot(AUTOSAVE_SLOT)`. Which slot to use is an open question; the placeholder is slot 1 overwrite.
7. Add the NpcDirector `game_loaded` resync.
8. Build the save menu: a `pause` action toggles a panel with 3 slot rows, each with Save and Load buttons plus a Close button. `FOCUS_ALL`, `grab_focus` on the first button, `cancel` closes it. Follow the action_list_menu.gd pattern. Pause the clock while the menu is open.
9. Add an F1 debug button "save slot 1 / load slot 1". This is optional.

## Tests (`tests/unit/test_save_logic.gd`, `test_save_manager.gd`, `test_save_menu.gd`)
- Mid-quest round-trip: set the quest active plus objective progress, a timer, an override, a rumor, a hidden NPC and a spawned NPC. Save, reset, load. Every field must match, `NpcDirector` blocks/positions must equal the pre-save ones, and `events_fired` must block a re-fire.
- RNG: roll, save, roll X, load, roll again. The result must equal X.
- Emitting `day_changed` writes the autosave file.
- Migrate: a v1 dict comes back unchanged, a dict with no version gets defaulted, and a future version is rejected.
- Menu: the first button has focus, `cancel` closes it, and every button is `FOCUS_ALL`.
- Finish with `bash tools/check_all.sh` passing.

## Godot APIs to verify
- `FileAccess.open(path, FileAccess.WRITE)` + `store_string`
- `FileAccess.file_exists`
- `JSON.stringify(data, "\t")`
- How `user://` behaves under the headless GUT run
- Int vs float after a JSON parse (ints come back as floats, so cast on load)
- `get_tree().paused` vs `GameClock.paused` for the menu
- How to find the player node (group name?)

## Risks
- JSON turns ints into floats, so `roll_counter`, `rng_seed` and memory days must be cast with `int()`.
- `set_total_minutes` must not replay `minute_changed`, otherwise rules, events and timers fire again.
- Autosave runs mid-`advance_minutes` loop.
- `_ensure_*_seeded` lazy seeding: anything missing from the save gets re-seeded from data, which is acceptable.

## Open questions (add to open-questions.md)
- Section 18.9 fields have no runtime source yet.
- No `pesos`, player `name` or `trait` fields exist in GameState. Write defaults or omit them?
- Autosave slot: dedicated 4th slot, or overwrite slot 1/current?
- `season` is not in ClockMath. Derive it, or leave it `""`?
- The extra top-level keys above are not in section 15. This needs user OK, since editing section 15 is a design-doc change.
- Where the menu opens from (the `pause` action vs a title screen) and whether there is a "new game".
