# Spec card: rumors

## Purpose
Rumors spread through gossip, radio and social media; the player can start, stop or correct them. Feeds discoverable NPCs, side content and the information-climate city-state variable.

## Data files and schema sections
`/data/rumors/<id>.json`, schema at data-templates section 14: `id`, `text_key`, `truth` (example value `partly_true`; full enum OPEN), `start_locations`, `spread_rate` (example `0.3`), `channels` (weights per channel, example `{ gossip: 1.0, radio: 2.0, social_media: 3.0 }`), `effects_when_believed` (effects array), `can_be_corrected_by` (list of correction IDs).
Discoverable NPC example, `/data/npcs/jeepney_barker_manong_ben.json` (section 3.1): `discovery: { hints, appear_when, locations, reveal_effect }` and `unlock_on_favor: { quest, reward }`, `services: [ { id, cost, stops } ]`.

## Rules and numbers
- Rumors spread via gossip, radio, social media (design brief 6.5); channel weights multiply `spread_rate` (section 14).
- Believing a rumor applies `effects_when_believed`; a correction in `can_be_corrected_by` stops it (prompt sequence Step 17).
- Media NPC channels with different reach/reliability: Ate Weng (Radyo Ilog), vlogger Bimbo, student journalist Nico.
- Discoverable QoL NPCs (section 3.1) surface via rumor-driven `discovery.hints` + `appear_when` condition; an `unlock_on_favor` quest grants a `services` entry (e.g. `jeepney_fast_travel`).
- Demo requirement (Step 17): three sample rumors, one leading to discovering Manong Ben with working fast travel between three stops.
- Saved with the game as part of the save data shape (see systems/save-load.md).

## Interfaces
- Rumor system (TBD — not yet created). Uses `ConditionEvaluator`/`EffectRunner` for belief/correction effects (see systems/condition-effect-engine.md).
- Functions: TBD.

## Required tests
- Hearing a rumor, then finding and completing Manong Ben's favor unlocks his fast-travel service (Step 17 test).
- A correction in `can_be_corrected_by` stops the rumor's spread/effects.
- Rumor state persists through save/load.
- Channel weights scale spread correctly (radio/social_media spread faster than gossip per the 1.0/2.0/3.0 example).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 3.1 (discoverable NPC), 14 (rumors)
- docs/design/UGNAYAN_design_brief.md section 6.5
- docs/design/UGNAYAN_prompt_sequence.md Prompt 17 (Discoverable QoL NPC and rumors)
