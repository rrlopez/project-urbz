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
- GameState fields: `trust: int`, `influence: int`, `factions: Dictionary` keyed by `GameState.FACTION_IDS` (`residents`, `machine`, `business`, `media`, `church_civil`); no clamping applied yet (open, see open-questions.md).
- GameState functions: `add_trust(n)`, `add_influence(n)`, `add_faction(id, n)` — each emits an EventBus signal.
- EventBus signals: `trust_changed(value: int)`, `influence_changed(value: int)`, `faction_changed(id: String, value: int)`.
- Effects (EffectRunner, live): `add_trust`, `add_influence`, `faction_delta` — route through the GameState functions above so signals fire.
- Condition (ConditionEvaluator, live): `debt` (direction, npc, gte) via `GameState.debt_total` — see systems/kuwaderno.md.
- HUD: `scripts/ui/reputation_hud.gd` + `scenes/ui/reputation_hud.tscn`, Trust/Influence labels, updates on the signals above.
- Debug: F1 debug panel has +10/-10 Trust/Influence buttons (`scripts/ui/debug_panel.gd`).

## Required tests
- `add_trust`/`add_influence`/`faction_delta` effects correctly update GameState and emit signals (tests/unit/test_reputation_state.gd, test_reputation_hud.gd).
- A debug command can set Trust/Influence/faction values for testing dialogue/quest gates (debug panel buttons, test_kuwaderno_debug_samples.gd).

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.2
- docs/design/UGNAYAN_prompt_sequence.md Prompt 11 (Reputation, factions and Kuwaderno)
