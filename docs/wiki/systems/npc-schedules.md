# Spec card: npc-schedules

## Purpose
NPCs driven by JSON schedules keyed by day type, with overrides, so the city feels alive without hand-scripting. Players can learn and exploit schedules.

## Data files and schema sections
`/data/npcs/<id>.json`, schema at data-templates section 3:
```json
{
  "schedules": {
    "weekday": [
      { "from": "05:30", "to": "08:00", "location": "sari_sari_store", "activity": "open_store", "mood": "grumpy" }
    ],
    "fiesta": [ { "from": "06:00", "to": "23:00", "location": "plaza_kapitolyo", "activity": "sell_snacks", "mood": "festive" } ]
  },
  "schedule_overrides": [
    { "id": "late_night_open", "when": { "flag": "store_saved_from_demolition" }, "priority": 10,
      "add_blocks": [ { "day_type": "weekday", "from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open", "mood": "proud" } ] },
    { "id": "avoid_store_after_flood", "when": { "city": { "var": "flood_readiness", "lte": 20 }, "day_type": "typhoon_warning" },
      "priority": 20, "replace_day_type": "typhoon_warning",
      "blocks": [ { "from": "00:00", "to": "24:00", "location": "chapel_shelter", "activity": "help_evacuees", "mood": "determined" } ] }
  ]
}
```

## Rules and numbers
- Schedule blocks: `from`, `to`, `location`, `activity`, `mood`, keyed by day type: `weekday`, `weekend`, `payday`, `fiesta`, `typhoon_warning`, `typhoon_landfall`, `election_week`, `brownout` (section 0, 3).
- Overrides have an `id`, a `when` condition (via ConditionEvaluator — see systems/condition-effect-engine.md), and a `priority`. An override either `add_blocks` (layers extra blocks onto the day type) or sets `replace_day_type` + `blocks` (replaces the whole day's schedule).
- Resolution order (section 16 point 3): pick the day type, apply the highest-priority matching override, fall back to the NPC's base schedule, then fall back to the schedule template.
- Needs and personality modify schedules (example: a tired NPC skips the market; a gossipy one lingers at the poso when there's news) — exact modifier mechanics beyond overrides: OPEN.
- Only fully simulate NPCs in the active district; others get a cheap "expected location" lookup and snap into place on player arrival (Step 9, world-layout 4.1/4.2).
- Player-driven change is trigger-and-effect, never hand-scripted exceptions (design brief 8.2).
- Five Tabing-Ilog NPCs to build first (Step 9): lola_pacing, jun_jun_pacheco, kapitan_gar, sol_camacho, ka_dencio, with weekday and weekend schedules.
- Debug: floating text above NPC head shows current activity (toggle).

## Interfaces
- Autoload/system: schedule resolver (TBD name) — given time + day type, finds the active block and walks the NPC to that location/anchor (uses systems/locations-anchors.md).
- Uses: `ConditionEvaluator` for override `when` conditions.
- Functions: TBD.

## Required tests
- NPCs move between locations through the day (Step 9 test).
- Time-jump debug tool confirms NPCs land in the correct location for the jumped-to time.
- A higher-priority override wins over a lower-priority one when both match; an unmatched override's blocks are not applied.
- `replace_day_type` fully replaces the base day's blocks; `add_blocks` layers on top.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 0, 3, 16
- docs/design/UGNAYAN_prompt_sequence.md Prompt 9 (NPC basics and schedules)
- docs/design/UGNAYAN_design_brief.md sections 8.1, 8.2
