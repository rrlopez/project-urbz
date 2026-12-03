# Spec card: reputation

## Purpose
Dual reputation (Community Trust, Influence) plus five faction standings, so the same action is judged differently by different groups and the two main axes feed and fight each other.

## Data files and schema sections
Stored in GameState, not /data content (see systems/condition-effect-engine.md). Faction list is fixed canon, not JSON-authored.

## Rules and numbers
- **Community Trust:** gained by helping neighbors, showing up, keeping promises. Unlocks community projects, mutual aid, protests, volunteer networks, grassroots district access (design brief 6.2).
- **Influence:** gained by connections, favors, money, offices. Unlocks permits, contracts, appointments, campaign machinery, elite spaces.
- Trust and Influence feed and fight each other: Influence can fund projects but gaining it dishonestly costs Trust; Trust wins elections but holding office forces compromise.
- Five factions, fixed standing dimensions: Residents (Samahang Ilog), The Machine (Ang Pamilya), Business, Media, Church and Civil Society.
- Effects (prompt sequence Step 11): `add_trust`, `add_influence`, `faction_delta` all work and must be wired to GameState.
- HUD shows Trust and Influence indicators.

## Interfaces
- GameState fields: trust, influence, faction_standings (dict of 5 factions) — TBD exact names, part of the condition-effect-engine GameState (see systems/condition-effect-engine.md).
- Effects: `add_trust`, `add_influence`, `faction_delta` (TBD implementation).
- Functions: TBD.

## Required tests
- `add_trust`/`add_influence`/`faction_delta` effects correctly update GameState and HUD.
- A debug command can set Trust/Influence/faction values for testing dialogue/quest gates.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.2
- docs/design/UGNAYAN_prompt_sequence.md Prompt 11 (Reputation, factions and Kuwaderno)
