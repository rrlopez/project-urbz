# Spec card: save-load

## Purpose
Persist and restore full game state (clock, player, world, NPCs, Kuwaderno) so schedules, NPC positions and quest states resume correctly after reload.

## Data files and schema sections
Save data shape at data-templates section 15:
```json
{
  "version": 1,
  "clock": { "day": 12, "time": "14:30", "season": "dry", "day_type": "weekday" },
  "player": { "name": "", "trait": "masipag", "needs": {}, "inventory": [], "trust": 12, "influence": 4, "pesos": 350 },
  "factions": { "residents": 15, "machine": -5, "business": 0, "media": 3, "civil_society": 2 },
  "city": { "housing_security": 55, "flood_readiness": 30, "corruption_level": 70, "community_cohesion": 52, "economic_health": 45, "information_climate": 40 },
  "flags": ["met_lola", "met_kapitan_gar"],
  "quests": { "arrival_first_week": "done", "bullying_court": "active" },
  "npcs": { "lola_pacing": { "state": "active", "location": "poso", "traits": {}, "relationship": 12, "memories": [], "active_overrides": [] } },
  "spawned_npcs": [], "kuwaderno": {}, "timers": [], "rumors": []
}
```
Stats/skills/jobs additions, section 18.9: `stats`, `growth_points`, `skills`, `perks`, `titles`, `jobs`, `check_log`.

## Rules and numbers
- Save includes (section 15, prompt sequence Step 19): clock, player (incl. needs, inventory, trust, influence, pesos), factions, city, flags, quests, NPC states/traits/memories/active_overrides, spawned_npcs, Kuwaderno, timers, rumors, plus stats/skills/jobs (section 18.9).
- Always include a `version` field and write migration code when the schema changes (section 15).
- 3 save slots; a basic save/load menu.
- Autosave at the start of each day (see systems/clock-calendar.md `day_changed` signal).
- Determinism: seed the save's RNG state so reloading a `chance`/check roll does not change outcomes (section 16 point 6).
- After loading, schedules, NPC positions and quest states must resume correctly (not just raw data — derived state like active schedule block must be recomputed or restored).
- Step 17 additions not yet in the save shape above (see docs/wiki/open-questions.md): `GameState.rumors` (Array of `{id, reach, believed, corrected}`,
  matches the section 15 sketch's top-level `rumors: []` field, just not yet written/read by a SaveManager) and `GameState.unlocked_services`
  (Array[String], e.g. `["jeepney_fast_travel"]`; no section 15 field exists for it yet). Both reset to empty in `GameState.reset()`, ready
  for Step 19's SaveManager to pick up the same way it will for `quest_progress`/`npc_relationships`/etc.
- Step 18 addition not yet in the save shape above: `GameState.events_fired` (Array[String] of scripted event ids, e.g. `["barangay_meeting"]`,
  data_templates.md section 13) — no section 15 field exists for it yet either. Resets to empty in `GameState.reset()`, same deferred-to-Step-19
  treatment as the Step 17 fields above. See scripts/events/event_runner.gd, docs/wiki/systems/scripted-events.md.

## Interfaces
- Autoload: `SaveManager` (TBD — not yet created).
- Functions: TBD (save(slot), load(slot), migrate(version)).

## Required tests
- Save mid-quest, quit, reload: quest state, NPC schedules, NPC positions, and rumor state all match pre-save state (Step 19 test).
- Loading an older-version save runs the migration hook without data loss (once a second version exists).
- Autosave fires at the start of each in-game day.
- Reloading does not change a previously-rolled `chance`/check outcome (seeded RNG restored from save).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 15 (save shape), 18.9 (stats/skills/jobs save additions), 16 (determinism)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 19 (Save and load)
