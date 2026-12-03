# Spec card: npc-traits-memory

## Purpose
NPCs have traits that shift with events and memories of what the player did, both feeding dialogue, routines, jobs, gossip and endings.

## Data files and schema sections
Part of `/data/npcs/<id>.json`, schema at data-templates section 4 — OPEN: file missing (see open-questions.md). Trait field example verified in design brief 8.1: `"traits": { "trusting": 0.6, "bitter": 0.2, "hopeful": 0.5, "afraid": 0.3, "loyal": 0.9 }`.

## Rules and numbers
- Each NPC has 3-5 traits on a 0-1 spectrum (design brief 8.3). Named examples: trusting, bitter, hopeful, afraid, loyal.
- Traits are nudged by events via a `trait_delta` effect (prompt sequence Step 12).
- Trait-driven modifiers: example given — `afraid >= 0.7` changes a dialogue variant and may make the NPC avoid public schedule blocks. Other thresholds: OPEN.
- Traits affect dialogue options, jokes, routines, and what the NPC will risk for the player; show changes visually (posture, outfit, decor) — exact visual rules OPEN.
- Memory tags: weight, day, public flag, with slow decay (Step 12). Exact decay rate: OPEN.
- Dialogue conditions can check both traits and memory tags.
- NPCs remember who the player helped, betrayed, or spoke about publicly; memory feeds dialogue, jobs, gossip, routines and endings (design brief 8.5).
- Demonstration case (Step 12): helping Lola Pacing's store changes a trait, adds a memory, and changes her dialogue greeting.
- Debug view shows an NPC's current traits and memories.

## Interfaces
- Effect: `trait_delta` (TBD implementation, part of EffectRunner — see systems/condition-effect-engine.md).
- Condition keys: trait and memory-tag checks (TBD exact key names, OPEN pending data templates).
- Functions: TBD.

## Required tests
- Performing the Lola Pacing store-help action changes her trust-related trait, adds a memory, and the debug view reflects both.
- Dialogue greeting differs before/after the change.
- Memory weight decays over time (once decay rate is known).

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 12 (NPC traits and memory)
- docs/design/UGNAYAN_design_brief.md sections 8.3, 8.5
- docs/design/UGNAYAN_data_templates.md section 4 — MISSING, see open-questions.md
