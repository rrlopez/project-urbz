# Status

## Current step
Prompt sequence Step 11 done (Reputation, factions and Kuwaderno).

## Last completed
Step 11: GameState gained `debts`, `promises`, `pinned_connections`, and signal-emitting `add_trust`/`add_influence`/`add_faction`/`add_debt`/`set_promise`/`add_clue` (plus `debt_total`/`debt_value`), so the HUD and Kuwaderno UI update live. Five fixed faction ids (residents, machine, business, media, church_civil). `debt` condition and `add_debt`/`set_promise` effects are now live (de-stubbed) in both ConditionEvaluator/EffectRunner and the data validators, backed by a new `data/rules/debt_sizes.json` (placeholder small/medium/large = 1/3/5). Kuwaderno panel (Debts/Promises/Clues/People tabs) toggles on the `notebook` action, pauses GameClock and locks player input like dialogue does (restoring prior state on close), and refuses to open while dialogue is open; Clues tab shows an auto-grid of cards with display-only connecting strings from `pinned_connections`. New ReputationHud shows Trust/Influence. F1 debug panel gained a button that loads 3 sample clues + 2 sample debts + 1 connection, plus +/-10 Trust/Influence buttons. Lola Pacing and Jun-Jun intro dialogues each gained one `add_debt` and one `add_clue` choice. `bash tools/check_all.sh` passes (316/316 tests, up from 270/270).

## Next
Prompt 12 (NPC traits and memory), then the Stats/skills/perks addendum — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels (only Clues-tab cards are focusable); acceptable since no row-level actions exist yet, but must be fixed before any step adds per-row interaction (e.g. forgiving a debt). See open-questions.md.
- `notebook` action shares the Tab key with Godot's built-in focus-cycling (`ui_focus_next`); if a Clues-tab card has focus, Tab cycles focus instead of closing the panel. `cancel`/K/controller Y still close it reliably. Flagged, not fixed.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), Step 9 items (NPC walk speed / snap-on-jump threshold placeholders), Step 10 item (NPC-to-dialogue linking only supports one dialogue per NPC), and new Step 11 items (debt expiry/real size values, clue text source convention, trust/influence/faction clamping still unresolved, Kuwaderno People-tab scope before Step 12, Kuwaderno row focus-navigability) — all to tune/decide in playtest or with the user.
