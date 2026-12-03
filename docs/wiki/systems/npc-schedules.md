# Spec card: npc-schedules

## Purpose
NPCs driven by JSON schedules keyed by day type, with overrides, so the city feels alive without hand-scripting. Players can learn and exploit schedules.

## Data files and schema sections
`/data/npcs/<id>.json`, schema at data-templates section 3 — OPEN: file missing (see open-questions.md). Concrete example given in design brief section 8.1 (verified, reproduced below).

```json
{
  "id": "lola_pacing",
  "traits": { "trusting": 0.6, "bitter": 0.2, "hopeful": 0.5, "afraid": 0.3, "loyal": 0.9 },
  "schedules": {
    "weekday": [
      {"from": "05:30", "to": "08:00", "location": "sari_sari_store", "activity": "open_store"},
      {"from": "08:00", "to": "09:00", "location": "poso", "activity": "gossip"},
      {"from": "09:00", "to": "18:00", "location": "sari_sari_store", "activity": "tend_store"}
    ]
  },
  "schedule_overrides": [
    {"if": "store_saved_from_demolition", "add_block": {"from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open"}}
  ]
}
```

## Rules and numbers
- Schedule blocks: time, location, activity, mood — keyed by day type: weekday, weekend, payday, fiesta, typhoon warning, election week (design brief 8.1).
- Needs and personality modify schedules (example: a tired NPC skips the market; a gossipy one lingers at the poso when there's news).
- Overrides use `if` (a condition, via ConditionEvaluator — see systems/condition-effect-engine.md) and `add_block`, with priority and conditions (prompt sequence Step 9). Exact priority mechanics: OPEN.
- Only fully simulate NPCs in the active district; others get a cheap "expected location" lookup and snap into place on player arrival (Step 9, world-layout 4.1/4.2).
- Player-driven change is trigger-and-effect, never hand-scripted exceptions (design brief 8.2).
- Five Tabing-Ilog NPCs to build first (Step 9): lola_pacing, jun_jun_pacheco, kapitan_gar, sol_camacho, ka_dencio, with weekday and weekend schedules.
- Debug: floating text above NPC head shows current activity (toggle).

## Interfaces
- Autoload/system: schedule resolver (TBD name) — given time + day type, finds the active block and walks the NPC to that location/anchor (uses systems/locations-anchors.md).
- Uses: `ConditionEvaluator` for override conditions.
- Functions: TBD.

## Required tests
- NPCs move between locations through the day (Step 9 test).
- Time-jump debug tool confirms NPCs land in the correct location for the jumped-to time.
- Override with a satisfied condition adds its block; unsatisfied condition does not.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 9 (NPC basics and schedules)
- docs/design/UGNAYAN_design_brief.md section 8.1, 8.2
- docs/design/UGNAYAN_data_templates.md section 3 — MISSING, see open-questions.md
