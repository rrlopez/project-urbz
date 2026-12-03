# Step 9 plan: NPC basics and schedules
Goal: five JSON-driven NPCs walk between Tabing-Ilog locations by day type + time, with priority/conditional overrides; inactive-district NPCs snap to their expected location. Debug floating activity text.

## Files
- New: scripts/npc/schedule_resolver.gd (class_name ScheduleResolver, RefCounted, pure static: parse HH:MM, block-contains-minute incl. wrap past midnight and "24:00", resolve_blocks(npc, day_type, matcher: Callable), active_block(blocks, minute)).
- New: scripts/npc/npc_director.gd (autoload `NpcDirector`, after LocationService): spawns NPCs, listens to minute_changed/day_type_changed, assigns targets; holds `active_district` (default "tabing_ilog").
- New: scripts/npc/npc_character.gd (class_name NpcCharacter, CharacterBody3D + NavigationAgent3D): `set_target(pos)`, `snap_to(pos)`, `set_activity_text(t)`.
- New: scenes/npc/npc.tscn (capsule mesh, Label3D name, Label3D activity hidden by default, NavigationAgent3D).
- New data: data/npcs/{lola_pacing,jun_jun_pacheco,kapitan_gar,sol_camacho,ka_dencio}.json; name/activity keys in data/text/en.json.
- Change: scripts/core/event_bus.gd (signals below), scripts/ui/debug_panel.gd (activity-text toggle button), scripts/core/data_validator.gd + tools/validate_data.py (NPC schema), project.godot (autoload), scripts/districts/tabing_ilog_test.gd (call NpcDirector.spawn_district after nav sync).

## Data / schema
Templates section 3 (id, display_name, tier, faction, home_location, schedule_template, schedules, schedule_overrides), section 0 day types, section 1 conditions (`when`), section 16 pt 3 resolution order. Only fields needed now; others optional and passed through.
Validation: id matches filename, snake_case; day-type keys in the section 0 list; blocks have from/to HH:MM (to may be "24:00"), location exists in data/locations, activity snake_case; override id unique per NPC, int priority, exactly one of add_blocks / (replace_day_type + blocks); add_blocks entries need day_type.

## Signals / autoloads
- EventBus: `npc_block_changed(npc_id: String, location_id: String, activity: String)`, `debug_npc_activity_toggled(visible: bool)`.
- Consumes: minute_changed, day_type_changed; GameClock.get_minute_of_day/get_day_type; ConditionEvaluator.evaluate; LocationService.get_anchor_position; DataRegistry.get_ids("npcs")/get_entry.

## Tasks (ordered)
1. ScheduleResolver pure functions + unit tests (no scene).
2. Override resolution: matching overrides via injected matcher (ConditionEvaluator.evaluate in prod); highest-priority replace wins whole day; add_blocks of matching overrides layer on top (later/higher priority wins on overlap); no schedule for day type -> fall back to "weekday" ONLY if confirmed (see Q3), else template, else home_location.
3. Five NPC JSON files, weekday + weekend, using only the six Tabing-Ilog locations; run validate_data.py.
4. Validator rules in both Python and DataValidator + tests with bad fixtures.
5. npc.tscn + NpcCharacter (nav-agent walk, `snap_to`).
6. NpcDirector: spawn under district node at expected position; per minute, recompute block; on change emit npc_block_changed and set_target (active district) or store expected location only (inactive). `npc_district(id)` derived from home_location's district file; `set_active_district(id)` snaps all NPCs of that district.
7. Time jump: on jumps > threshold, snap instead of walk (so jump tool lands them).
8. Debug toggle for activity Label3D via panel button -> EventBus signal.

## Tests
test_schedule_resolver.gd (block lookup, midnight wrap, 24:00, gaps), test_schedule_overrides.gd (priority wins, unmatched not applied, replace vs add), test_npc_director.gd (expected location after jump_hours; inactive NPC gets no walk, snaps on activation), validator fixtures.

## Godot APIs to verify (verify-api)
NavigationAgent3D target_position/get_next_path_position/is_navigation_finished; Label3D billboard; whether GameClock.jump_hours emits minute_changed once or per minute (drives snap logic).

## Risks
Nav map not synced at spawn (~20 frames, Step 8 note) -> spawn after district's existing sync wait. Per-minute recompute for 5 NPCs is cheap; no streaming yet.

## Open questions (add to open-questions.md)
1. Blocks have no `anchor` field in section 3; use first anchor of location? (plan: yes, empty anchor).
2. Template's home_upstairs / chapel_shelter don't exist in Tabing-Ilog; new NPC files use only the six locations.
3. Missing day type (e.g. payday) fallback: base `weekday`? `schedule_template` files (data/schedules/) undefined — skip template step or stub?
4. Gaps between blocks: stay put or go home_location?
5. NPC walk speed / snap-on-jump threshold: placeholder export, tune later.
6. Personalities/details for jun_jun, kapitan_gar, sol_camacho, ka_dencio (faction, tier, age) not in design snippets read; fill only required fields, flag rest.
7. Caller asked for step9-plan.md; written as step-9.md per planner convention.
