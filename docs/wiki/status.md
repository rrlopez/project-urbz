# Status

## Current step
Prompt sequence Step 14 done (bullying_court side quest).

## Last completed
Step 14: `QuestRunner` gained a `type == "side_quest"` branch (same state vocabulary/
signals as quest_node/web, gated on `available_when` instead of `requires`, kept in a
separate `_recheck_side_quests()` pass so re-promoting a side quest never re-opens a
web sibling a prior web completion locked back down) plus pure helper
`scripts/quests/side_quest_logic.gd` (`is_available`, `solution_allowed`,
`visible_solutions`, `pending_ripples`). A dialogue choice's `choice_id` of
`"<quest_id>:<solution_id>"` picks a solution (effects run, then done/failed via
`fail_state`); `ripple[]` entries fire once each (tracked in new
`GameState.side_quest_ripples_fired`). New GameState fields `npc_relationships`/
`active_schedule_overrides` (+ `get_relationship`/`add_relationship`/
`add_schedule_override`) and EventBus signals `relationship_changed`/
`schedule_overrides_changed`. `relationship_delta`/`npc_relationship` and
`add_schedule_override` are now live (de-stubbed) in EffectRunner/ConditionEvaluator.
`ScheduleResolver.resolve_blocks`'s `matcher` signature changed to `(when,
override_id) -> bool` so `NpcDirector` can force-activate an override by id
(GameState.active_schedule_overrides) even when it has no `when` at all (now optional);
`NpcDirector` also re-resolves one NPC on `schedule_overrides_changed`. Authored
`data/quests/bullying_court.json` (4 solutions incl. one hidden until a flag, a reveal
clue, a comedy beat, a fail path -> `followup_quest` warn-not-crash, a ripple) and a
minimal placeholder `data/quests/arrival_first_week.json` (self-completing `wait_until`
quest_node, so `bullying_court`'s gate is reachable in normal play — required widening
`QuestRunner._check_wait_until_objectives` to self-start an `available` wait_until
node). New NPCs `tonyo_bully`/`teacher_maam_rosario` (data/npcs/, with schedules and
force-only `schedule_overrides`) and dialogue files `tonyo_bully_intro.json`/
`teacher_maam_rosario_intro.json`; `jun_jun_pacheco_intro.json` gained the quest-offer
and `organize_older_kids` choices (giver stays one dialogue file, no new NPC schema
field) plus his own `plays_after_school` override. data_validator.gd/validate_data.py
both gained side_quest validation (required fields, giver/actors/location/reveal refs,
unique solution ids, `add_schedule_override` payload checks, `fail_state.followup_quest`
warn-not-error, `check`s need `fail_forward`). `bash tools/check_all.sh` passes
(439/439 tests, up from 404/404).

## Next
Continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md (Prompt 15 onward).

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels (only Clues-tab and Quests-tab rows are focusable Buttons); acceptable since no row-level actions exist yet for those three tabs, but must be fixed before any step adds per-row interaction (e.g. forgiving a debt). See open-questions.md.
- `notebook` action shares the Tab key with Godot's built-in focus-cycling (`ui_focus_next`); if a Clues-tab card has focus, Tab cycles focus instead of closing the panel. `cancel`/K/controller Y still close it reliably. Flagged, not fixed.
- `avoid_public_blocks` trait modifier (afraid >= 0.7) is computed and tested but not wired into schedule resolution: no field marks a schedule block "public" yet. See open-questions.md.
- `go_to` quest objectives and the longcut node's `use_object` objectives have no real in-game trigger yet (no `EventBus.location_entered` emitter, no clinic scene/objects); tests drive both directly. See open-questions.md.
- `bullying_court`'s `fail_state.followup_quest` (`court_gang_rumor`) doesn't exist yet (depends on the rumor system, Step 17+); warns at validate-time and at runtime, never crashes. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), Step 9 items (NPC walk speed / snap-on-jump threshold placeholders), Step 10 item (NPC-to-dialogue linking only supports one dialogue per NPC), Step 11 items (debt expiry/real size values, clue text source convention, trust/influence/faction clamping still unresolved, Kuwaderno row focus-navigability), Step 12 items (what makes a schedule block "public" so `avoid_public_blocks` can be wired in, no condition key yet for trait-driven dialogue-variant modifiers like `dialogue_nervous_variant`/`sarcastic_variant`), Step 13 items (no `location_entered` emitter or clinic scene/objects yet, `quest_progress` not in the section 15 save shape, the objective schema's new `label_key` field not in the design doc, both `accept_stamp`/`walk_away` choices complete the shortcut node identically), and new Step 14 items (`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired` not in the section 15 save shape, a side_quest solution's `steps[]` has no runtime objective schema, `bullying_court`'s `fail_state.followup_quest` (`court_gang_rumor`) doesn't exist yet) — all to tune/decide in playtest or with the user.
