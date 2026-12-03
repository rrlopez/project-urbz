# Spec card: npc-traits-memory

## Purpose
NPCs have traits that shift with events and memories of what the player did, both feeding dialogue, routines, jobs, gossip and endings.

## Data files and schema sections
Trait definitions, `/data/rules/traits.json`, schema at data-templates section 4:
```json
{
  "traits": [ { "id": "trusting", "low_label": "suspicious", "high_label": "trusting" },
              { "id": "bold", "low_label": "meek", "high_label": "bold" } ],
  "effects": [
    { "trait": "afraid", "gte": 0.7, "modifiers": ["dialogue_nervous_variant", "avoid_public_blocks", "refuse_risky_favors"] },
    { "trait": "bold", "gte": 0.7, "modifiers": ["join_protests", "confront_antagonists"] },
    { "trait": "bitter", "gte": 0.7, "modifiers": ["sarcastic_variant", "refuse_gifts"] }
  ]
}
```
Memory (save data), section 4: `{ "npc": id, "memories": [ { "tag", "day", "weight", "public" } ] }`. Dialogue conditions use `{ "memory": { "npc": id, "tag": tag } }`.

Decay rates, `/data/rules/memory.json`, schema follows the `needs.json` convention (data-templates section 11):

```json
{
  "decay_per_week": { "private": 0.25, "public": 0.1 },
  "min_weight": 0.0
}
```

These numbers are placeholders to tune in playtests, not final balance.

## Rules and numbers
- Each NPC has 3-5 traits, each a `0.0-1.0` float (`trait_limits` min/max in NPC file, section 3; design brief 8.3). Named examples: trusting, bitter, hopeful, afraid, loyal, bold.
- Traits are nudged by events via the `trait_delta` effect (section 2; prompt sequence Step 12).
- Trait-driven modifiers at `gte: 0.7` (section 4): afraid → `dialogue_nervous_variant`, `avoid_public_blocks`, `refuse_risky_favors`; bold → `join_protests`, `confront_antagonists`; bitter → `sarcastic_variant`, `refuse_gifts`.
- Traits affect dialogue options, jokes, routines, and what the NPC will risk for the player; show changes visually (posture, outfit, decor) — exact visual rules OPEN.
- Memory tags carry `day`, `weight`, `public`. Rule: "memories decay slowly (`weight -= decay_per_week`)" and public memories spread to neighbors through the rumor system (section 4). `decay_per_week` is 0.25/week for private memories and 0.1/week for public memories, `min_weight` 0.0 (memory removed below this) — see `/data/rules/memory.json`; these are placeholders to tune in playtests.
- NPCs remember who the player helped, betrayed, or spoke about publicly; memory feeds dialogue, jobs, gossip, routines and endings (design brief 8.5).
- Demonstration case (Step 12): helping Lola Pacing's store changes a trait, adds a memory, and changes her dialogue greeting.
- Debug view shows an NPC's current traits and memories.

## Interfaces
- Effect: `trait_delta` (TBD implementation, part of EffectRunner — see systems/condition-effect-engine.md).
- Condition keys: `npc_trait`, `memory` tag check (see systems/condition-effect-engine.md).
- Functions: TBD.

## Required tests
- Performing the Lola Pacing store-help action changes her trust-related trait, adds a memory, and the debug view reflects both.
- Dialogue greeting differs before/after the change.
- A trait at `gte 0.7` activates its listed modifiers (e.g. afraid NPC avoids public blocks).
- Memory weight decays over time: private memories lose 0.25/week, public memories lose 0.1/week, and a memory is removed once weight reaches `min_weight` (0.0).

## Source refs
- docs/design/UGNAYAN_data_templates.md section 4 (traits.json, memory shape); section 11 (rules-file schema convention)
- data/rules/memory.json (decay rate values, placeholder)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 12 (NPC traits and memory)
- docs/design/UGNAYAN_design_brief.md sections 8.3, 8.5
