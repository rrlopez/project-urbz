# Status

## Current step
Prompt sequence Step 17 done (discoverable QoL NPC and rumors).

## Last completed
Step 17: `RumorLogic` (pure spread/correction math) + `RumorSystem` autoload
(`start_rumor`/`believe_rumor`/`correct_rumor`, spreads on `EventBus.hour_changed`)
with live `start_rumor`/`unlock_service` effects and a `service_unlocked`
condition in EffectRunner/ConditionEvaluator/GameState. Three sample rumors
(`data/rumors/*.json`); hearing the Manong Ben one is a new Lola Pacing dialogue
choice that sets `heard_barker_rumor`. `DiscoveryLogic` (pure) + `NpcDirector`
reveal the hidden discoverable NPC `jeepney_barker_manong_ben` once his
`appear_when` matches and the player reaches his location (`reveal_effect` once).
His favor quest `barker_lost_coin_purse` is a 3-route web (shortcut/longcut/
sidedoor, longcut requirement-free) whose completion runs `unlock_on_favor.reward`
-> `unlock_service`. New `FastTravel` autoload offers free travel between three
existing Tabing-Ilog stops (tricycle_terminal, sari_sari_store, poso — the design
template's palengke_row/poblacion stops don't exist yet) via a dialogue stop-list
reusing `quest_choice_made`. F1 debug panel gained start/correct-rumor buttons and
a force-15:00-weekday button. Both validators extended for rumor/discovery/
unlock_on_favor schemas. `bash tools/check_all.sh` passes (532/532 tests, up from
490/490).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md (cultural
references, added after Prompt 17, then Prompt 18: the Barangay Meeting).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels; fix before any step adds per-row interaction. See open-questions.md.
- `avoid_public_blocks` trait modifier is not wired into schedule resolution (no "public" block field yet); `go_to`/`use_object` quest objectives have no real in-game trigger/target; warn or test-drive directly, never crash.
- New migrant-family NPCs and Manong Ben are minimal placeholders (no full characterization/dialogue depth yet); flagged for a stereotype review once they get real content. See open-questions.md.
- Crowd-density visual variant and a "neutral" between-thresholds drain state are undecided; current scene variants only cover the four worked threshold examples. See open-questions.md.
- Rumor `truth` enum and `can_be_corrected_by` have no real in-game trigger beyond the debug button yet; `reach` is a single global 0..1 value, not per-location. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`/`rumors`/`unlocked_services`/`GameState.city`), Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism, double-spawn no-op placeholder, vacancy candidate ranking, `relocated` state semantics, migrant-family stereotype review), Step 16 items (crowd-density threshold, neutral between-thresholds variant, overlapping world_state priority), and new Step 17 items (rumor `truth` enum unused, `reach` is global not per-location, `can_be_corrected_by` has no normal-play trigger, Manong Ben stereotype review) — all to tune/decide in playtest or with the user.
