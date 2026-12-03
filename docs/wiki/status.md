# Status

## Current step
Prompt sequence Step 12 done (NPC traits and memory).

## Last completed
Step 12: GameState gained per-NPC `npc_traits`/`npc_memories` (lazy-seeded from NPC data, clamped to `trait_limits`), with `get_trait`/`add_trait`/`add_memory`/`has_memory`/`get_memories`/`get_active_modifiers`/`decay_memories`, plus `npc_trait_changed`/`npc_memory_added` signals. New `data/rules/traits.json` defines 6 traits and 3 gte-0.7 modifier effects; a pure `TraitRules` helper computes active modifiers and daily memory decay (`decay_per_week/7` off `EventBus.day_changed`, removed at `min_weight` 0.0, per `data/rules/memory.json`). `npc_trait`/`memory` conditions and `trait_delta`/`add_memory` effects are now live (de-stubbed) in ConditionEvaluator/EffectRunner, with matching checks added to both data_validator.gd and validate_data.py (unknown trait id, out-of-range value, undeclared memory tag, recursing through all/any/not). F1 debug panel gained an NPC-cycle button showing that NPC's traits/active modifiers/memories. Lola Pacing's "help the store" dialogue choice now nudges `trusting` +0.1 and adds a `helped_store` memory that unlocks a grateful greeting variant. `bash tools/check_all.sh` passes (357/357 tests, up from 316/316).

## Next
The Stats/skills/perks addendum (after Prompt 12), then Prompt 13 (quest runner and web nodes) — continue the prompt sequence from docs/design/UGNAYAN_prompt_sequence.md.

## Known issues
- Kuwaderno's Debts/Promises/People tabs render rows as plain non-focusable Labels (only Clues-tab cards are focusable); acceptable since no row-level actions exist yet, but must be fixed before any step adds per-row interaction (e.g. forgiving a debt). See open-questions.md.
- `notebook` action shares the Tab key with Godot's built-in focus-cycling (`ui_focus_next`); if a Clues-tab card has focus, Tab cycles focus instead of closing the panel. `cancel`/K/controller Y still close it reliably. Flagged, not fixed.
- `avoid_public_blocks` trait modifier (afraid >= 0.7) is computed and tested but not wired into schedule resolution: no field marks a schedule block "public" yet. See open-questions.md.

## Blocked
None.

## Open design decisions pending
See docs/wiki/open-questions.md (cross-referenced with file paths for every unresolved item): camera tuning, main-scene choice, placeholder defaults from Steps 2-5, Step 6 items (`need_lt`, pesos/wallet field, trust/influence/faction/city clamping, RNG seed, `late_year` season value), Step 8 items (district layout/scale, anchor names for 3 locations, store pocket-interior scene, unlocks.json, player_room as outdoor placeholder), Step 9 items (NPC walk speed / snap-on-jump threshold placeholders), Step 10 item (NPC-to-dialogue linking only supports one dialogue per NPC), Step 11 items (debt expiry/real size values, clue text source convention, trust/influence/faction clamping still unresolved, Kuwaderno row focus-navigability), and new Step 12 items (what makes a schedule block "public" so `avoid_public_blocks` can be wired in, no condition key yet for trait-driven dialogue-variant modifiers like `dialogue_nervous_variant`/`sarcastic_variant`) — all to tune/decide in playtest or with the user.
