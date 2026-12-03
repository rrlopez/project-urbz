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
- UI: Kuwaderno panel (TBD scene name), focus-navigable (input-controls rule).
- Effects: `add_debt`, `add_clue`, promise `set` (TBD implementation, part of EffectRunner).
- Functions: TBD.

## Required tests
- Debug command populates 3 clues and 2 debts; all appear in the correct tab.
- Dialogue-triggered `add_debt`/`add_clue` effects show up in the Kuwaderno immediately.
- Every tab is reachable and navigable by keyboard/controller alone.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.3
- docs/design/UGNAYAN_prompt_sequence.md Prompt 11 (Reputation, factions and Kuwaderno)
