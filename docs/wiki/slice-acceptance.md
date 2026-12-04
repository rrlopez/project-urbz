# Vertical slice acceptance checklist

A human run of the real game (not automated tests), derived from the vertical
slice goal (design brief section 11: "prove the core loop is fun in 30-45
minutes") and the Prompt 20 test (docs/design/UGNAYAN_prompt_sequence.md: "a
friend can play from the main menu through the Barangay Meeting without help
from you"). Run from a built/exported build or the editor's Play button, not
a unit test. Check each box; note any failure with how to reproduce it.

## Setup
- [ ] Launch to the main menu; start **New Game**.

## Intro and core loop
- [ ] Complete the intro (arrival, first debt, finding the Kuwaderno).
- [ ] Use all 5 need objects: fridge, bed, shower, TV, water pump (Poso).
- [ ] Talk to all 5 starter NPCs: Lola Pacing, Jun-Jun, Kapitan Gar, Sol Camacho, Ka Dencio.

## Barangay clearance (3 separate playthroughs/reloads, one route each)
- [ ] Shortcut route via Matibag's office.
- [ ] Longcut route via clinic favors.
- [ ] Side-door route via the stamp clerk.
- [ ] Each route delivers a different clue/debt/flag outcome.

## Kuwaderno
- [ ] Open the Kuwaderno (K) and see debts, clues and active quests listed correctly.

## Side content
- [ ] Trigger and complete the bullying_court side quest (any solution).

## Barangay Meeting (Act 1 climax, 3 separate playthroughs/reloads)
- [ ] Reach the Barangay Meeting and see the `community_resists` outcome.
- [ ] Reach the Barangay Meeting and see the `deal_brokered` outcome.
- [ ] Reach the Barangay Meeting and see the `chaos` outcome.
- [ ] Each outcome shows a visible world consequence afterward (NPC positions/dialogue/city variables).

## Save/load
- [ ] Save mid-quest, quit to main menu, reload, and confirm quest state, NPC schedules and positions all resume correctly.

## General health (throughout the whole run)
- [ ] No crash at any point.
- [ ] No stuck state (unresponsive input, a menu/dialogue that won't close, a quest with no way forward).
- [ ] No unreadable text (HUD, dialogue, Label3D names/signage, Kuwaderno) at any window size you test.

## Sign-off
- [ ] Tester name/date:
- [ ] Build/commit tested:
- [ ] Pass / Fail (list failures above with repro steps):
