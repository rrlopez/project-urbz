# Spec card: rumors

## Purpose
Rumors spread through gossip, radio and social media; the player can start, stop or correct them. Feeds discoverable NPCs, side content and the information-climate city-state variable.

## Data files and schema sections
Rumor schema at data-templates section 14 — OPEN: file missing (see open-questions.md).

## Rules and numbers
- Rumors spread via gossip, radio, social media (design brief 6.5). Media NPC channels with different reach/reliability: Ate Weng (Radyo Ilog), vlogger Bimbo, student journalist Nico.
- Believing a rumor applies its effects; corrections can stop it (prompt sequence Step 17).
- Rumors tie into discoverable QoL NPCs: discovery hints, conditional appearance (time, day type, flags), unlock-on-favor mini quests (same step).
- Demo requirement (Step 17): three sample rumors, one of which leads to discovering Manong Ben (the jeepney barker, data templates section 3.1 — OPEN, same missing file) with working fast travel between three stops.
- Saved with the game as part of the save data shape (see systems/save-load.md).

## Interfaces
- Rumor system (TBD — not yet created). Uses `ConditionEvaluator`/`EffectRunner` for belief/correction effects (see systems/condition-effect-engine.md).
- Functions: TBD.

## Required tests
- Hearing a rumor, then finding and completing Manong Ben's favor unlocks his fast-travel service (Step 17 test).
- Correcting a rumor stops its spread/effects.
- Rumor state persists through save/load.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.5
- docs/design/UGNAYAN_prompt_sequence.md Prompt 17 (Discoverable QoL NPC and rumors)
- docs/design/UGNAYAN_data_templates.md sections 3.1, 14 — MISSING, see open-questions.md
