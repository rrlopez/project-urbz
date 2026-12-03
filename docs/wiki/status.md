# Status

## Current step
Prompt sequence Step 10 done (Dialogue system).

## Last completed
Step 10: Node-based dialogue (DialogueLogic/BarkLogic pure static, matcher injected like ScheduleResolver) driven by DialogueRunner and BarkDirector autoloads. Walking up to an NPC and pressing interact now opens dialogue (NPC TalkArea + `interactable_npc` group, routed via interaction_detector); DialogueRunner locks player input and pauses GameClock while open (restoring prior pause state on end), and `cancel` can exit from any node. Choices show/hide by `requires` and run `effects` through the existing ConditionEvaluator/EffectRunner; `relationship_delta` stays the pre-existing stub (real values land in Step 12). Barks pick a random matching line via GameState.next_roll() and show ~4s above the NPC (Label3D). Dialogue UI (dialogue_box.tscn) is focus-navigable; choices also take keyboard 1-4 and controller X/Y/LB/RB while open, with no permanent InputMap rebind. Demo content: lola_pacing_intro and jun_jun_pacheco_intro (warm/sarcastic/funny, one flag-setting choice, one relationship choice each) plus bark files, localized via data/text/en.json. Dialogue/bark schema validated in both tools/validate_data.py and DataValidator; DataRegistry routes `dialogue/barks/*` to its own `barks` type to avoid id collisions. check_all.sh passes (270/270 tests, up from 238). First implementer run was cut off by a rate limit mid-task; a second run verified and continued from its partial work (fixed one real bug: incomplete test fixtures under tests/fixtures/data_barks/). Reviewer found no blocking issues.

## Next
Prompt 11 (Reputation, factions and Kuwaderno) — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
None yet.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (now cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, debt_sizes.json, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), and new Step 9 items (NPC walk speed / snap-on-jump threshold placeholders) — all to tune/decide in playtest or with the user.
