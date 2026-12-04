# Status

## Current step
Prompt sequence Step 20 done (vertical slice polish and playtest pass). A
Step 21 slice audit followed (docs/wiki/slice-audit.md). The prompt sequence
now continues with Steps 21-24 (stats/skills/perks, chunk streaming
prototype, jobs and careers, cultural references), added to
docs/design/UGNAYAN_prompt_sequence.md replacing the old unnumbered "extra"
blocks. Next to start: Prompt 21.

## Last completed
Step 20: vertical slice polish and playtest pass. `run/main_scene` is now
`scenes/ui/main_menu.tscn` (New Game/Continue/Load/Quit; `MainMenu` resets
GameState/GameClock/Needs and marks `GameState.is_new_game` before
`change_scene_to_file`, since cross-scene `await` after that call is unsafe —
see godot-api-notes.md 2026-12-04; the gameplay scene's own `_ready()`
consumes `is_new_game`/`SaveManager.pending_load_slot` instead). In-gameplay
`pause` now opens a new `PauseMenu` (Resume/Save-Load/Main Menu/Quit);
`SaveMenu` no longer self-opens on `pause` (exposes public `open()`/`close()`
and an `in_game` export so MainMenu's Load button can reuse its rows without
a Save option). `IntroDirector` (new scene node) plays a new, minimal
`data/dialogue/intro_arrival.json` on `EventBus.game_started_new`, reusing
Lola Pacing's existing first-debt effects and adding a `kuwaderno_found` flag
that now gates `KuwadernoPanel._open()`. `TutorialDirector` + `TutorialLogic`
walk a new `data/tutorial/tutorial_steps.json` (new data_templates.md section
19 + section 15 `tutorial.completed_steps` save key) showing one
`TutorialPrompt` at a time for move/interact/needs/Kuwaderno/routines,
advancing on movement input or the first matching EventBus signal (generic
per-arity dispatch, same pattern as the new `EventLog` autoload). New debug/
playtest tooling: `EventLog` (ring buffer of the last 50 EventBus emissions),
`BugReport` (F8 -> `user://bug_report_<unix_time>.txt`, full
`SaveManager.snapshot()` + last 50 events), `RouteLog` (appends
`user://route_log.jsonl` on every quest_node route start/completion). New
docs: `docs/wiki/known-issues.md` (consolidated checklist) and
`docs/playtest-script.md`. `bash tools/check_all.sh` passes (606/606, up
from 567/567 at the end of Step 19).

## Next
Prompt 21: stats, skills and perks (see
docs/design/UGNAYAN_prompt_sequence.md). After that, Prompt 22 (chunk
streaming prototype, on a git branch), Prompt 23 (jobs and careers), Prompt
24 (cultural references). Also open: playtesting/tuning the placeholders
listed in docs/wiki/known-issues.md.

## Known issues
See docs/wiki/known-issues.md (consolidated from this section plus every
still-unchecked docs/wiki/open-questions.md item, Step 20).

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`/`rumors`/`unlocked_services`/`GameState.city`), Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism, double-spawn no-op placeholder, vacancy candidate ranking, `relocated` state semantics, migrant-family stereotype review), Step 16 items (crowd-density threshold, neutral between-thresholds variant, overlapping world_state priority), Step 17 items (rumor `truth` enum unused, `reach` is global not per-location, `can_be_corrected_by` has no normal-play trigger, Manong Ben stereotype review), and new Step 18 items (`clues_collected` has no count condition key, `vergara_rep` stereotype review, `add_schedule_override` has no un-force mechanism) — all to tune/decide in playtest or with the user.
