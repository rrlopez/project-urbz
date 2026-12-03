# Spec card: kuwaderno

## Purpose
Tita Nena's notebook — the player's signature-mechanic UI: a case board tracking debts, promises, evidence/clues, NPC relationship notes and active favors/quests.

## Data files and schema sections
Backed by GameState (debts, clues, promises) — not standalone /data content. Clue/evidence item shapes may reference data-templates (quest/clue schema) — OPEN pending the missing file (see open-questions.md).

## Rules and numbers
- Presented as a case board UI: pages pinned, strings connecting clues (design brief 6.3).
- Tracks: debts (who owes you, whom you owe — utang na loob — with deadlines), evidence pages (embankment fraud; collectible, can be forged or altered), NPC relationship notes and story threads, open favors and active quests.
- Debts can be spent, forgiven, traded, or used as leverage; calling in or ignoring a debt changes NPC behavior.
- UI tabs (prompt sequence Step 11): Debts, Promises, Clues, People. A "Sarili" (Self) tab for spending Growth Points is added later (stats/skills work, after Prompt 12).
- Clues displayed as pinned cards on a board with optional connecting strings.
- Debt entries show who owes whom and the size.
- Effects that must work: `add_trust`, `add_influence`, `faction_delta`, `add_debt`, `add_clue`, `set` (for promises) — Step 11.
- Toggle key: K or Tab (input-controls `notebook` action).
- Demo requirement (Step 11): a debug command adds 3 sample clues and 2 sample debts; dialogue choices (Prompt 10) can add debts/clues that appear here.

## Interfaces
- GameState fields: `debts: Array` (dicts: id, direction, npc, size, note_key, created_day, due_day), `promises: Array` (dicts: id, npc, text_key, due_day, state), `pinned_connections: Array` (dicts: from, to), `clues: Dictionary` (pre-existing).
- GameState functions: `add_debt(dict) -> String` (auto id, created_day from GameClock), `set_promise(dict)` (insert or update by id), `add_clue(id)`, `debt_total(direction, npc) -> int`, `debt_value(size) -> int` (reads `data/rules/debt_sizes.json`, placeholder small/medium/large = 1/3/5).
- EventBus signals: `debt_added(debt)`, `clue_added(clue_id)`, `promise_changed(promise)`, `kuwaderno_opened()`, `kuwaderno_closed()`.
- Effects (EffectRunner, live): `add_debt`, `add_clue`, `set_promise` (promise key; `set_promise`'s payload fields are not deep-validated, unlike `add_debt`'s).
- Condition (ConditionEvaluator, live): `debt` (direction, npc, gte).
- UI: `scripts/ui/kuwaderno.gd` + `scenes/ui/kuwaderno.tscn` (TabContainer: Debts, Promises, Clues, People), `scripts/ui/clue_board.gd` (auto-grid cards + display-only connecting strings from `pinned_connections`), `scripts/ui/kuwaderno_format.gd` (pure static row/grid formatting). Toggles on the `notebook` action, closes on `notebook` or `cancel`; pauses GameClock and locks player input while open (restores prior state on close); refuses to open while DialogueRunner is open. Debts/Promises/People rows are plain Labels, not individually focusable (only Clues cards are focusable Buttons) — tab-level navigation satisfies "every tab is reachable," but row-level focus is an open gap if a future step adds per-row actions (see open-questions.md). Known risk: `notebook` shares the Tab key with Godot's built-in focus-cycling, so Tab may cycle focus instead of closing the panel when a Clues card has focus; `cancel`/K/controller Y always work.
- Debug: F1 debug panel `KuwadernoSamplesButton` loads `data/debug/kuwaderno_samples.json` (3 clues, 2 debts, 1 connection) through EffectRunner.

## Required tests
- Debug command populates 3 clues and 2 debts; all appear in the correct tab (test_kuwaderno_debug_samples.gd).
- Dialogue-triggered `add_debt`/`add_clue` effects show up in the Kuwaderno immediately (test_dialogue_kuwaderno.gd).
- Every tab is reachable and navigable by keyboard/controller alone (test_kuwaderno_panel.gd) — row-level focus not yet covered, see Interfaces note above.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.3
- docs/design/UGNAYAN_prompt_sequence.md Prompt 11 (Reputation, factions and Kuwaderno)
