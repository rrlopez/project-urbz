# Status

## Current step
Prompt sequence Step 13 done (quest runner and the first web nodes).

## Last completed
Step 13: new autoload `QuestRunner` (scripts/quests/quest_runner.gd) owns quest/web
state transitions (locked/available/active/done/failed), driven by EventBus signals
(`flag_set`/`trust_changed`/`influence_changed`/`faction_changed` re-check `requires`;
`npc_talk_requested`/`action_finished`/`quest_choice_made`/the new `location_entered`
drive go_to/talk_to/use_object/choice objectives; `minute_changed`/`day_changed` poll
have_item/wait_until objectives and timer expiry) via pure helper `QuestLogic`
(scripts/quests/quest_logic.gd: `objective_met`, `next_state`, `timer_expired`,
`web_route_warnings`). GameState gained `quest_states`/`quest_progress`/`quest_timers`
plus `get_quest_state`/`set_quest_state` (+ `quest_state_changed` signal); new
`quest_objective_completed`/`quest_timer_expired`/`quest_choice_made`/`location_entered`
EventBus signals. `quest` condition and `start_quest`/`set_quest_state` effects are now
live (de-stubbed) in ConditionEvaluator/EffectRunner (both delegate to QuestRunner); a
dialogue choice's new optional `choice_id` field emits `quest_choice_made` (Decision 2).
data_validator.gd/validate_data.py both gained quest/web/objective/timer validation
(required fields, dangling location/npc refs, schema-legal-but-unsupported objective
types warn not error, `delivers` has clue+suspense+comedy, a web's route-diversity
warning via `QuestLogic`/`web_route_warnings`, every `check` in `requires` has
`fail_forward`). Authored `web_act1_clearance` with its 3 real nodes
(`clearance_shortcut_matibag`/`clearance_longcut_clinic`/`clearance_sidedoor_stamps`,
each completable end-to-end with its own clue/debt/flag), new minimal locations
(`matibag_office_branch`/`tabing_ilog_clinic`/`stamp_clerk_stall`, data-only, no scene
geometry yet) and NPCs (`rex_matibag`, `clerk_ningning`), plus 3 new dialogue files.
Kuwaderno gained a 5th "Quests" tab (one focusable Button row per active/done/failed
quest, via new pure helper `scripts/ui/quest_format.gd`). `bash tools/check_all.sh`
passes (404/404 tests, up from 357/357).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md (Prompt 14 onward).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels (only Clues-tab and now Quests-tab rows are focusable Buttons); acceptable since no row-level actions exist yet for those three tabs, but must be fixed before any step adds per-row interaction (e.g. forgiving a debt). See open-questions.md.
- `notebook` action shares the Tab key with Godot's built-in focus-cycling (`ui_focus_next`); if a Clues-tab card has focus, Tab cycles focus instead of closing the panel. `cancel`/K/controller Y still close it reliably. Flagged, not fixed.
- `avoid_public_blocks` trait modifier (afraid >= 0.7) is computed and tested but not wired into schedule resolution: no field marks a schedule block "public" yet. See open-questions.md.
- `go_to` quest objectives and the longcut node's `use_object` objectives have no real in-game trigger yet (no `EventBus.location_entered` emitter, no clinic scene/objects); tests drive both directly. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), Step 9 items (NPC walk speed / snap-on-jump threshold placeholders), Step 10 item (NPC-to-dialogue linking only supports one dialogue per NPC), Step 11 items (debt expiry/real size values, clue text source convention, trust/influence/faction clamping still unresolved, Kuwaderno row focus-navigability), Step 12 items (what makes a schedule block "public" so `avoid_public_blocks` can be wired in, no condition key yet for trait-driven dialogue-variant modifiers like `dialogue_nervous_variant`/`sarcastic_variant`), and new Step 13 items (no `location_entered` emitter or clinic scene/objects yet, `quest_progress` not in the section 15 save shape, the objective schema's new `label_key` field not in the design doc, both `accept_stamp`/`walk_away` choices complete the shortcut node identically) — all to tune/decide in playtest or with the user.
