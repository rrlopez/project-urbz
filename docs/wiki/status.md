# Status

## Current step
Step 21A (camera occlusion) done and committed. Prompt sequence updated
(2026-12-05): Prompts 20B–28 replace the old unnumbered extras with numbered
steps matching the mechanics addendum (economy, relationships, build mode,
mini-activities, collectibles/culture). Next to start: Prompt 20B (Mechanics
Lab).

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

## Also completed (polish, not a numbered prompt-sequence step)
Lighting pass (docs/wiki/plans/step-lighting-pass.md): `tabing_ilog_test.tscn`'s
Environment moved to a shared `resources/world/district_environment.tres`
(reused via NodePath, same pattern as `DayNightLighting`'s DirectionalLight3D
reference) and its `DirectionalLight3D` now sweeps yaw (east-to-west,
`ClockMath.sun_yaw`) alongside its existing pitch. New
`scripts/world/environment_lighting.gd` (`EnvironmentLighting`) drives the
scene's sky/ambient color and ambient energy from new `ClockTuning`
night/dawn_dusk/day keyframes via generalized `ClockMath.keyframe_color`/
`keyframe_float` helpers (sun_color/sun_energy now call the same helpers,
behavior unchanged). All new keyframe/yaw values are placeholders pending a
human playtest pass (F1 debug clock jump through night/dawn/noon/dusk) —
see docs/wiki/open-questions.md. `bash tools/check_all.sh` passes (690/690,
up from 606/606).

Lighting follow-up (playtest, 2026-12-05): fixed Step 4's sun pitch being 90 deg out
of phase (shone down at sunrise, horizontal at noon, up from under the ground all
afternoon) and the near-black night. One sun/moon elevation model in ClockMath now
drives light direction, color, energy, sky and ambient; the light becomes the moon
at night (zero energy at the horizon hides the swap) and moves smoothly per frame
(`GameClock.get_total_minutes_float()`). Placeholders pending playtest.
`bash tools/check_all.sh` passes (682/682). Step 21A (camera occlusion) closed and committed with /finish-step 21A.

## Next
Prompt 20B: Mechanics Lab. Then: 21 (stats/skills/perks, save v2), 22
(economy/inventory, save v3), 23 (relationships), 24 (jobs/careers), 25
(chunk streaming + player_room cutaway, on a branch), 26 (build mode), 27
(mini-activities), 28 (collectibles/cultural refs/photo mode). See
docs/design/UGNAYAN_prompt_sequence.md. Also open: playtesting/tuning the
placeholders listed in docs/wiki/known-issues.md.

## Known issues
See docs/wiki/known-issues.md (consolidated from this section plus every
still-unchecked docs/wiki/open-questions.md item, Step 20).

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-9, Step 10-14 items (NPC-to-dialogue linking, debt/clue/trust-influence-faction clamping unresolved, Kuwaderno row focus-navigability, `avoid_public_blocks` wiring, `location_entered`/clinic triggers, save-shape gaps for `quest_progress`/`npc_relationships`/`active_schedule_overrides`/`side_quest_ripples_fired`/`rumors`/`unlocked_services`/`GameState.city`), Step 15 items (`until_flag` return timing, absence-acknowledgment mechanism, double-spawn no-op placeholder, vacancy candidate ranking, `relocated` state semantics, migrant-family stereotype review), Step 16 items (crowd-density threshold, neutral between-thresholds variant, overlapping world_state priority), Step 17 items (rumor `truth` enum unused, `reach` is global not per-location, `can_be_corrected_by` has no normal-play trigger, Manong Ben stereotype review), and new Step 18 items (`clues_collected` has no count condition key, `vergara_rep` stereotype review, `add_schedule_override` has no un-force mechanism) — all to tune/decide in playtest or with the user.
