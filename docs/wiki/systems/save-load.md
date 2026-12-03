# Spec card: save-load

## Purpose
Persist and restore full game state (clock, player, world, NPCs, Kuwaderno) so schedules, NPC positions and quest states resume correctly after reload.

## Data files and schema sections
Save data shape at data-templates section 15 — OPEN: file missing (see open-questions.md).

## Rules and numbers
- Save includes (prompt sequence Step 19): clock, player, needs, factions, city, flags, quests, NPC states, traits, memories, spawned NPCs, Kuwaderno, timers, rumors, and seeded random state.
- Includes a version field and a migration hook.
- 3 save slots.
- Autosave at the start of each day (see systems/clock-calendar.md `day_changed` signal).
- A basic save/load menu.
- After loading, schedules, NPC positions and quest states must resume correctly (not just raw data — derived state like active schedule block must be recomputed or restored).
- Depends on every other system's state shape being stable before this card can be fully specified: needs (systems/needs.md), reputation/city/factions (systems/reputation.md, systems/city-state.md), quests (systems/quests-webs.md), NPC traits/memory (systems/npc-traits-memory.md), Kuwaderno (systems/kuwaderno.md), rumors (systems/rumors.md), collectibles (systems/collectibles.md).

## Interfaces
- Autoload: `SaveManager` (TBD — not yet created).
- Functions: TBD (save(slot), load(slot), migrate(version)).

## Required tests
- Save mid-quest, quit, reload: quest state, NPC schedules, NPC positions, and rumor state all match pre-save state (Step 19 test).
- Loading an older-version save runs the migration hook without data loss (once a second version exists).
- Autosave fires at the start of each in-game day.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 19 (Save and load)
- docs/design/UGNAYAN_data_templates.md section 15 — MISSING, see open-questions.md
