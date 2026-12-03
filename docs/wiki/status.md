# Status

## Current step
Prompt sequence Step 9 done (NPC basics and schedules).

## Last completed
Step 9: Five JSON-driven NPCs (lola_pacing, jun_jun_pacheco, kapitan_gar, sol_camacho, ka_dencio) in data/npcs/, each with weekday/weekend schedules across the six Tabing-Ilog locations. ScheduleResolver (pure static) finds the active block for a day type/minute, with override priority (`replace_day_type` wins whole day, `add_blocks` layers on top, unmatched ignored) via ConditionEvaluator. NpcDirector autoload (after LocationService) spawns NpcCharacter (CharacterBody3D + NavigationAgent3D) scenes, walks NPCs in the active district each minute, and only tracks an expected location (snap on activation) for others. Large clock jumps snap instead of walk (burst-counts minute_changed calls per frame against a threshold, since GameClock emits one signal per in-game minute with no collapsed-delta form). F1 debug panel toggle shows floating Label3D activity text per NPC via EventBus signals. NPC schema validated in both tools/validate_data.py and DataValidator. check_all.sh passes (238/238 tests, up from 205). Reviewer found no blocking issues (one cosmetic doc-formatting slip in godot-api-notes.md, fixed).

## Next
Prompt 10 (Dialogue system) — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (now cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, debt_sizes.json, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), and new Step 9 items (NPC walk speed / snap-on-jump threshold placeholders) — all to tune/decide in playtest or with the user.
