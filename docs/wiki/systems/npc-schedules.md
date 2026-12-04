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
- `ScheduleResolver` (scripts/npc/schedule_resolver.gd, pure static, no autoload): `parse_hhmm`, `block_contains_minute` (handles midnight wrap and `"24:00"`), `active_block(blocks, minute)`, `resolve_blocks(npc_data, day_type, matcher: Callable)` — falls back to the NPC's own `weekday` schedule when the requested day type is missing; returns `{}` from `active_block` on a gap. Step 14: `matcher`'s signature is `(when, override_id) -> bool` (was `(when) -> bool`), so the production matcher can force-activate an override by id before falling back to evaluating `when`.
- `NpcDirector` autoload (scripts/npc/npc_director.gd, registered after `LocationService`): `spawn_district(district_id)` (despawns/respawns, so reloading a scene doesn't leak stale NPCs), `npc_district(id)`, `set_active_district(id)` (snaps all NPCs of that district into place). Recomputes each NPC's block on `minute_changed`/`day_type_changed`/`schedule_overrides_changed` (Step 14: re-resolves just that one NPC); walks NPCs in the active district via `NpcCharacter.set_target`, snaps the rest or on a detected clock jump (burst-counts `minute_changed` calls received before the next `_process` frame against `snap_threshold_minutes`). On a gap, falls back to the NPC's `home_location` with empty activity.
- `NpcCharacter` (scripts/npc/npc_character.gd, CharacterBody3D + NavigationAgent3D, scenes/npc/npc.tscn): `set_target(pos)`, `snap_to(pos)`, `set_activity_text(t)`, `set_activity_label_visible(v)`.
- Uses: `ConditionEvaluator.evaluate` for override `when` conditions; `LocationService.get_anchor_position` (empty anchor always, since schedule blocks have no `anchor` field — falls back to the location's first anchor).
- Signals: `EventBus.npc_block_changed(npc_id, location_id, activity)`, `EventBus.debug_npc_activity_toggled(visible)`, `EventBus.schedule_overrides_changed(npc_id)` (Step 14, from `GameState.add_schedule_override`/the `add_schedule_override` effect).
- Force-activated overrides (Step 14): `GameState.active_schedule_overrides[npc_id] -> Array[String]` of override ids added by the `add_schedule_override` effect, regardless of that override's own `when`. An override's `when` is now optional — omitting it means the override can *only* become active via force-activation, never automatically (`ConditionEvaluator.evaluate(null)` is always true, so treating a missing `when` as "always matches" would defeat the point). First real overrides using this: `tonyo_bully`'s `plays_at_court`, `teacher_maam_rosario`'s `court_patrol`, `jun_jun_pacheco`'s `plays_after_school` (all data/npcs/*.json, no `when`).

## Required tests
- NPCs move between locations through the day (Step 9 test).
- Time-jump debug tool confirms NPCs land in the correct location for the jumped-to time.
- A higher-priority override wins over a lower-priority one when both match; an unmatched override's blocks are not applied.
- `replace_day_type` fully replaces the base day's blocks; `add_blocks` layers on top.
- An override with no `when` never auto-matches; `GameState.add_schedule_override` force-activates it and `NpcDirector` re-resolves that NPC (Step 14 test).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 0, 3, 16
- docs/design/UGNAYAN_prompt_sequence.md Prompt 9 (NPC basics and schedules)
- docs/design/UGNAYAN_design_brief.md sections 8.1, 8.2
