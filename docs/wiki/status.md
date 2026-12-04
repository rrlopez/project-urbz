# Status

## Current step
Prompt sequence Step 16 done (city state and visible world change).

## Last completed
Step 16: seeded `GameState.city` from new `data/city_state/city_state.json` (six
variables, four `visual_thresholds`) via `seed_city_from_data()` (called from
`_ready()`/`reset()`); `set_city` now clamps 0-100 and skips the emit when a
value doesn't actually change. New autoload `CityVisuals` recomputes active
`world_state`s on `EventBus.city_var_changed` and emits the new
`city_world_state_changed(world_state, active)` signal only on transitions
(`is_active`/`active_world_states`/static `evaluate_thresholds` for tests). New
`CityVariantNode` (Node3D, `@export world_state`/`show_when_active`) shows/hides
itself off that signal; `tabing_ilog_test.tscn` got four placeholder primitive-mesh
variants (clogged/cleared drains, orange marks, murals+festival lights) under a
`CityVariants` node, plus a new display-only `CityStatusHud` (six labels, below
ReputationHud). F1 debug panel gained 5 buttons (jump a variable across each named
threshold + a reset) driven by `data/debug/city_demos.json`. `validate_data.py`
gained `validate_city_state`/`validate_city_demos`. `bash tools/check_all.sh`
passes (490/490 tests, up from 469/469).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md (Prompt 17 onward: discoverable NPC + rumors).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels; fix before any step adds per-row interaction. See open-questions.md.
- `avoid_public_blocks` trait modifier is not wired into schedule resolution (no "public" block field yet); `go_to`/`use_object` quest objectives and `bullying_court`'s `fail_state.followup_quest` (needs Step 17+ rumors) have no real in-game trigger/target; warn or test-drive directly, never crash.
- New migrant-family NPCs are minimal placeholders (no characterization/dialogue/schedules yet); flagged for a stereotype review once they get real content. See open-questions.md.
- Crowd-density visual variant and a "neutral" between-thresholds drain state are undecided; current scene variants only cover the four worked threshold examples. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`, `bullying_court` followup quest), and new Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism now fixed as a bark but field not in design doc, double-spawn no-op placeholder, vacancy candidate ranking/`select_by` granularity unspecified, `relocated` state semantics beyond a home move unspecified, migrant-family NPCs need schedules + stereotype review) — all to tune/decide in playtest or with the user.
