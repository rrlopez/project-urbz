# Spec card: save-load

## Purpose
Persist and restore full game state (clock, player, world, NPCs, Kuwaderno) so schedules, NPC positions and quest states resume correctly after reload.

## Data files and schema sections
Save data shape at data-templates section 15:
```json
{
  "version": 1,
  "clock": { "day": 12, "time": "14:30", "season": "dry", "day_type": "weekday", "total_minutes": 16470, "forced_day_type": "" },
  "player": { "needs": {}, "inventory": {}, "trust": 12, "influence": 4, "position": { "x": 0, "y": 0, "z": 0 } },
  "factions": { "residents": 15, "machine": -5, "business": 0, "media": 3, "civil_society": 2 },
  "city": { "housing_security": 55, "flood_readiness": 30, "corruption_level": 70, "community_cohesion": 52, "economic_health": 45, "information_climate": 40 },
  "flags": ["met_lola", "met_kapitan_gar"],
  "quests": { "arrival_first_week": "done", "bullying_court": "active" },
  "quest_progress": { "bullying_court": { "objective_index": 1, "objective_started_day": 9 } },
  "npcs": { "lola_pacing": { "state": "active", "location": "poso", "traits": {}, "relationship": 12, "memories": [], "active_overrides": [] } },
  "npc_extra": { "lola_pacing": { "until_flag": "", "return_effects": [], "home_override": "" } },
  "spawned_npcs": [], "kuwaderno": {}, "timers": [], "rumors": [],
  "rng": { "seed": 1, "roll_counter": 0 },
  "unlocked_services": [], "events_fired": [], "side_quest_ripples_fired": {},
  "world_rules_fired": {}, "life_events_fired": {}, "vacancy_days": {}, "filled_vacancies": {},
  "tutorial": { "completed_steps": [] }
}
```
Stats/skills/jobs additions, section 18.9: `stats`, `growth_points`, `skills`, `perks`, `titles`, `jobs`, `check_log` — not yet written (no GameState fields exist for them yet; see open-questions.md).
`tutorial.completed_steps` (section 19, added Step 20): completed tutorial-step ids, so a reload/Continue doesn't re-show a finished prompt.

## Rules and numbers
- Save includes (section 15, prompt sequence Step 19): clock, player (needs, inventory, trust, influence, position), factions, city, flags, quests + quest_progress, NPC states/traits/memories/active_overrides + npc_extra (until_flag/return_effects/home_override), spawned_npcs, Kuwaderno, timers, rumors, rng, unlocked_services, events_fired, side_quest_ripples_fired, world_rules_fired, life_events_fired, vacancy_days, filled_vacancies, tutorial.completed_steps (Step 20).
- `player.name`/`player.trait`/`player.pesos` and a `season` save field are not written: no GameState field backs them yet (docs/wiki/open-questions.md).
- `npcs.<id>.location` is write-only (NpcDirector's live resolved block at save time); on load it is always recomputed by NpcDirector/ScheduleResolver, never restored from the file.
- `flags` is written as an array of the true-valued flag ids; on load it is rebuilt into a dict with each id set to `true`.
- Always include a `version` field and write migration code when the schema changes (section 15). `SaveLogic.migrate` (scripts/save/save_logic.gd) runs a step table from the save's declared version up to the current one; a missing `version` defaults to 1 with a warning, a version above current is rejected.
- 3 manual save slots ("Slot 1/2/3"), each with Save and Load buttons, plus a Close button, in a focus-navigable `SaveMenu` (scripts/ui/save_menu.gd) opened by the `pause` action and closed by `cancel`/Close. Opening it pauses `GameClock`.
- Autosave writes to a **dedicated** autosave slot (`SaveManager.AUTOSAVE_SLOT`), separate from and not counted among the 3 manual slots, at the start of each in-game day (`EventBus.day_changed`).
- Determinism: `GameState.rng_seed`/`roll_counter` are saved/restored under the top-level `rng` key, so reloading a `chance`/check roll does not change outcomes (section 16 point 6).
- After loading, schedules, NPC positions and quest states resume correctly: `GameClock.set_total_minutes`/`Needs.set_values` restore derived state without replaying signals, and `NpcDirector`'s `EventBus.game_loaded` handler despawns and respawns every NPC fresh from the restored `GameState`, snapping each into its freshly-resolved schedule block.

## Interfaces
- Autoload: `SaveManager` (scripts/save/save_manager.gd).
- Functions: `save_slot(slot: int) -> bool`, `load_slot(slot: int) -> bool`, `slot_info(slot: int) -> Dictionary` (`{}` if empty), `has_slot(slot: int) -> bool`, `slot_count() -> int`, `autosave_slot() -> int`.
- Pure helpers: `SaveLogic` (scripts/save/save_logic.gd) — `build(snapshot: Dictionary) -> Dictionary`, `migrate(data: Dictionary) -> Dictionary`, `slot_path(slot: int) -> String`.
- `GameState.to_save() -> Dictionary` / `from_save(d: Dictionary) -> void`; `GameClock.set_total_minutes(n: int) -> void`; `Needs.set_values(d: Dictionary) -> void`.
- `EventBus.game_saved(slot: int)` / `EventBus.game_loaded(slot: int)`.

## Required tests
- Save mid-quest, quit, reload: quest state, NPC schedules, NPC positions, and rumor state all match pre-save state (`tests/unit/test_save_manager.gd`).
- Loading an older-version save runs the migration hook without data loss (`tests/unit/test_save_logic.gd`; the migration step table is empty for v1, the first shape ever written).
- Autosave fires at the start of each in-game day (`tests/unit/test_save_manager.gd::test_day_changed_writes_the_autosave_slot`).
- Reloading does not change a previously-rolled `chance`/check outcome (seeded RNG restored from save, `tests/unit/test_save_manager.gd::test_rng_roll_sequence_is_unaffected_by_save_then_load`).
- `GameState.to_save()`/`from_save()` round-trip through an actual `JSON.stringify`/`JSON.parse_string` pass (`tests/unit/test_game_state.gd::test_to_save_from_save_round_trips_through_json`), since that's the real risk point (JSON turns ints into floats).
- Save menu: the first slot row's Save button has focus on open, `cancel` closes it, and every button is `FOCUS_ALL` (`tests/unit/test_save_menu.gd`).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 15 (save shape), 18.9 (stats/skills/jobs save additions), 16 (determinism)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 19 (Save and load)
- scripts/save/save_logic.gd, scripts/save/save_manager.gd, scripts/ui/save_menu.gd, scripts/core/game_state.gd (`to_save`/`from_save`), scripts/core/game_clock.gd (`set_total_minutes`), scripts/needs/needs_system.gd (`set_values`), scripts/npc/npc_director.gd (`_on_game_loaded`)
