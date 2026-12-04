# Status

## Current step
Prompt sequence Step 18 done (the Barangay Meeting scripted event).

## Last completed
Step 18: new scripted-events system. `EventLogic` (pure) + `EventRunner`
autoload watch `EventBus.minute_changed`, firing an unfired `data/events/*.json`
entry once its `trigger` passes and the clock hits its `time`; `EffectRunner`'s
`play_event` (moved out of `STUBBED_KEYS`) emits `EventBus.play_event_requested`,
which `EventRunner` listens for. First event `barangay_meeting`: convenes
kapitan_gar/ka_dencio/vergara_rep (new minor NPC)/lola_pacing at basketball_court
19:00 once `web_act1_clearance` is done, via a per-NPC schedule override, then
runs a dialogue with 4 gated choices (trust/influence/faction.residents/any
clearance clue) plus 1 ungated; on `dialogue_ended`, `pick_outcome` resolves
`community_resists`/`deal_brokered`/`chaos` (first matching `when` wins, `chaos`
catch-all), each with a flag, city-variable shift, NPC consequence (schedule
override/`move_npc_home`/`hidden`+`start_rumor`) and a matching dialogue branch.
`GameState.events_fired` guards re-firing. Validators extended for `events`
schema; F1 panel gained force-quest-done/force-18:59/trust-influence buttons.
`bash tools/check_all.sh` passes (552/552, up from 532/532).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md
(Prompt 19: Save and load).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels; fix before any step adds per-row interaction. See open-questions.md.
- `avoid_public_blocks` trait modifier is not wired into schedule resolution (no "public" block field yet); `go_to`/`use_object` quest objectives have no real in-game trigger/target; warn or test-drive directly, never crash.
- New migrant-family NPCs and Manong Ben are minimal placeholders (no full characterization/dialogue depth yet); flagged for a stereotype review once they get real content. See open-questions.md.
- Crowd-density visual variant and a "neutral" between-thresholds drain state are undecided; current scene variants only cover the four worked threshold examples. See open-questions.md.
- Rumor `truth` enum and `can_be_corrected_by` have no real in-game trigger beyond the debug button yet; `reach` is a single global 0..1 value, not per-location. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`/`rumors`/`unlocked_services`/`GameState.city`), Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism, double-spawn no-op placeholder, vacancy candidate ranking, `relocated` state semantics, migrant-family stereotype review), Step 16 items (crowd-density threshold, neutral between-thresholds variant, overlapping world_state priority), Step 17 items (rumor `truth` enum unused, `reach` is global not per-location, `can_be_corrected_by` has no normal-play trigger, Manong Ben stereotype review), and new Step 18 items (`clues_collected` has no count condition key, `vergara_rep` stereotype review, `add_schedule_override` has no un-force mechanism) — all to tune/decide in playtest or with the user.
