# Status

## Current step
Prompt sequence Step 19 done (save and load).

## Last completed
Step 19: save and load. `SaveLogic` (pure: `build`/`migrate`/`slot_path`) +
`SaveManager` autoload write/read `user://save_slot_<n>.json` as JSON (3
manual slots via `SaveManager.slot_count()`, plus a dedicated `AUTOSAVE_SLOT`
separate from and not counted among them, written on every `EventBus.day_changed`).
`GameState.to_save()`/`from_save(d)` cover the full section 15 shape plus the
extra bookkeeping keys added to data_templates.md section 15 this step (`rng`,
`unlocked_services`, `events_fired`, `quest_progress`, `side_quest_ripples_fired`,
`npc_extra` until_flag/return_effects/home_override, `world_rules_fired`,
`life_events_fired`, `vacancy_days`, `filled_vacancies`, next debt number),
re-casting every JSON-float-turned-int field with `int()`. `GameClock.set_total_minutes`
and `Needs.set_values` restore derived state without replaying
minute_changed/hour_changed/day_changed. `SaveManager` also saves/restores
player needs/inventory/trust/influence/position and the clock's
day/time/season/day_type/total_minutes/forced_day_type; `npcs.<id>.location`
is write-only from `NpcDirector.get_npc_location`, never restored (NpcDirector's
new `EventBus.game_loaded` handler despawns and respawns every active NPC
fresh, snapping each into its freshly-resolved schedule block instead).
`SaveMenu` (focus-navigable, opens on `pause`/closes on `cancel`, pauses the
clock while open) has one Save/Load row per manual slot; F1 panel gained
optional Save/Load Slot 1 buttons. `player.name`/`trait`/`pesos` and section
18.9's stats/skills/jobs fields are still not written (no GameState fields
exist for them). `bash tools/check_all.sh` passes (567/567, up from 552/552).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md
(Prompt 20, if any, or the next unimplemented item).

## Known issues
- `NpcDirector._on_game_loaded` respawns every active NPC regardless of district (no filter like `spawn_district` has); harmless with only one district, fix before district 2 ships. See open-questions.md.
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels; fix before any step adds per-row interaction. See open-questions.md.
- `avoid_public_blocks` trait modifier is not wired into schedule resolution (no "public" block field yet); `go_to`/`use_object` quest objectives have no real in-game trigger/target; warn or test-drive directly, never crash.
- New migrant-family NPCs and Manong Ben are minimal placeholders (no full characterization/dialogue depth yet); flagged for a stereotype review once they get real content. See open-questions.md.
- Crowd-density visual variant and a "neutral" between-thresholds drain state are undecided; current scene variants only cover the four worked threshold examples. See open-questions.md.
- Rumor `truth` enum and `can_be_corrected_by` have no real in-game trigger beyond the debug button yet; `reach` is a single global 0..1 value, not per-location. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`/`rumors`/`unlocked_services`/`GameState.city`), Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism, double-spawn no-op placeholder, vacancy candidate ranking, `relocated` state semantics, migrant-family stereotype review), Step 16 items (crowd-density threshold, neutral between-thresholds variant, overlapping world_state priority), Step 17 items (rumor `truth` enum unused, `reach` is global not per-location, `can_be_corrected_by` has no normal-play trigger, Manong Ben stereotype review), and new Step 18 items (`clues_collected` has no count condition key, `vergara_rep` stereotype review, `add_schedule_override` has no un-force mechanism) — all to tune/decide in playtest or with the user.
