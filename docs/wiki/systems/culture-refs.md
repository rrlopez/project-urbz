# Spec card: culture-refs

## Purpose
Sprinkle Philippine culture throughout the world so it reads twice: universal/funny to any player (layer one), richer for a Filipino player who can unlock a "Pinoy Note" (layer two). Satire targets power/bureaucracy/situations, never poor people or regions.

## Data files and schema sections
`cultural_ref` schema at data-templates section 17 — OPEN: file missing (see open-questions.md). Each reference needs a `cultural_ref` ID and tag in data so per-district coverage and discovery can be tracked.

## Rules and numbers
- Core principle: layer one is universal (readable from screen alone); layer two is local (Pinoy Note in the Kuwaderno, see systems/kuwaderno.md).
- Guardrails (also in `.claude/rules/narrative-writing.md`): no real brands/politicians/parties/tragedies — fictional only; aim at power/bureaucracy/situations, not poor people or regions; avoid stereotypes, flag anything questionable in open-questions.md; explain in-world first (NPC reaction), notebook second, never halting gameplay; prefer pictograms/body language/sound/simple mechanics so jokes survive translation.
- Reference categories (design brief 10A): A. visual/ambient gags (no explanation needed — tangled power lines, slipper of authority, sachet economy, pointing with lips, sign comedy, politician's-name-on-everything, ambient audio schedule); B. references as gameplay (Bahala na button, suki system, mano po, pasalubong, jeepney fare-pass mini-game, bayanihan house move, Filipino time, typhoon escalation, superstitions, tabi-tabi po); C. dialogue/storytelling (Tito/Tita address, fictional teleserye mirroring the main story, "did you eat?" greeting, hugot lines, Ber months, ribbon-cutting syndrome).
- Pinoy Notes: one or two funny sentences per reference; collectibles with set rewards (section 17 — OPEN for exact reward numbers).
- Density targets: about 3-5 references per district, plus anchor set pieces (jeepney fare pass, bayanihan house move, teleserye running gag, politician-name satire). Mix types: at least one ambient gag, one mechanic, one dialogue gag per district. Use cooldowns/variants to avoid repetition.
- Three worked examples to implement end to end (prompt sequence, culture-refs step): slipper-of-authority visual gag on Lola Pacing, Mano Po interaction with elders, politician-name-on-everything placements scaling with `corruption_level` (see systems/city-state.md, batch 7).

## Interfaces
- Validator/debug tool: per-district coverage checker (TBD, part of data-registry-validator — see systems/data-registry-validator.md).
- Discovery tracker: saved with the game (TBD fields).
- Functions: TBD.

## Required tests
- The three worked examples (slipper gag, Mano Po, politician-name satire) trigger and unlock their Pinoy Notes.
- Per-district coverage debug tool reports reference counts and flags districts under the 3-5 target.
- Discovery tracker persists across save/load (see systems/save-load.md, batch 7).

## Source refs
- docs/design/UGNAYAN_design_brief.md section 10A
- docs/design/UGNAYAN_prompt_sequence.md (cultural reference system step)
- .claude/rules/narrative-writing.md
- docs/design/UGNAYAN_data_templates.md section 17 — MISSING, see open-questions.md
