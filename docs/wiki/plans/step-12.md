# Step 12 plan: NPC traits and memory
Goal: live `trait_delta`/`add_memory` effects and `npc_trait`/`memory` conditions, trait modifiers from data/rules/traits.json, per-NPC memories with weekly decay in GameState, F1 debug view; Lola Pacing demo.

## Files
- New: data/rules/traits.json (section 4 example verbatim: 6 traits, 3 effects).
- Change: data/npcs/lola_pacing.json (add `traits` + `trait_limits` from section 3 example: trusting 0.6, bitter 0.2, hopeful 0.5, afraid 0.3, loyal 0.9; `memory_tags: ["helped_store"]` only).
- Change: data/dialogue/lola_pacing_intro.json, data/text/en.json (new key `lola.greet.grateful`, text per narrative rules).
- Change: scripts/core/game_state.gd, condition_evaluator.gd, effect_runner.gd, data_validator.gd, event_bus.gd, scripts/ui/debug_panel.gd (+ its .tscn if buttons are scene nodes), scripts/npc/npc_director.gd or schedule_resolver.gd (modifier hook only).
- New: scripts/npc/trait_rules.gd (static, pure: `active_modifiers(traits: Dictionary, rules: Dictionary) -> PackedStringArray`, `decay_memories(memories: Array, days: int, rules: Dictionary) -> Array`).
- Other NPC files: untouched (traits absent -> trait lookups fall back, see Open questions).

## Data / schema sections
Templates s.1 (`npc_trait` condition), s.2 (`trait_delta`), s.3 (`traits`, `trait_limits`, `memory_tags`), s.4 (traits.json, memory shape, `memory` condition, line 414 greeting variant), s.8 save `npcs.<id>.traits/memories` (line 725), s.11 rules convention, s.18.4 `add_memory {npc, tag}` (line 845). data/rules/memory.json as-is.

## Signals and autoloads
EventBus: `npc_trait_changed(npc_id: String, trait_id: String, value: float)`, `npc_memory_added(npc_id: String, tag: String)`. GameState owns state; decay listens to existing `EventBus.day_changed` (connected in GameState or a small `MemoryDecay` node; prefer GameState handler calling TraitRules).

## Ordered tasks
1. traits.json + validator: check trait ids unique, effect `trait` refs known ids, `gte` in 0..1; NPC `traits` keys must exist in traits.json, values 0..1; `trait_delta`/`npc_trait`/`memory`/`add_memory` refs: npc exists, trait known (memory tag must be in NPC `memory_tags`). Remove these from stub lists. Run validate_data.py.
2. GameState: `npc_traits: Dictionary` (npc -> {trait: float}, lazily seeded from NPC data on first read), `npc_memories: Dictionary` (npc -> Array of {tag, day, weight, public}). Funcs: `get_trait`, `add_trait(npc, trait, amount)` clamped to `trait_limits` (default 0..1 from s.3), `add_memory(npc, tag, weight, public)`, `has_memory(npc, tag)`, `get_memories`, `decay_memories(days)`. Include in reset() and any existing save/load dict.
3. TraitRules static helpers + unit tests (pure, no tree).
4. ConditionEvaluator: add `memory` key; `npc_trait` live via `_evaluate_threshold_dict`-style gte/lte on GameState.get_trait.
5. EffectRunner: `trait_delta` and `add_memory` live (payload defaults: see Open questions); emit signals via GameState.
6. Day hook: on `day_changed`, apply decay; memory removed when weight <= min_weight.
7. Modifier hook: public getter `get_active_modifiers(npc_id)`; wire `avoid_public_blocks` into schedule resolution only once "public block" is defined (Open q.) — implement getter + test now, gate avoidance.
8. Lola demo: `pc.offer_help` choice gains `trait_delta {lola_pacing, trusting, +0.1}` and `add_memory {lola_pacing, helped_store}`; greeting gets variant `{ "when": { "memory": {npc: lola_pacing, tag: helped_store} }, "text_key": "lola.greet.grateful" }` placed before default.
9. Debug panel: NPC selector (focus-navigable OptionButton or cycle button over `DataRegistry.get_ids("npcs")`) + Label listing traits, active modifiers, memories (tag/day/weight/public); refresh on the two new signals. Update test_debug_panel.gd.
10. Update scripts/debug/condition_effect_demo.gd line 60 expectation (npc_trait no longer stub). Run `bash tools/check_all.sh`.

## Tests to add
test_trait_rules.gd (modifiers at 0.69 vs 0.7; decay private -0.25/wk, public -0.1/wk, removal at 0.0), test_npc_traits_state.gd (clamp, lazy seed, reset), conditions/effects cases in test_condition_evaluator.gd / test_effect_runner.gd, test_data_validator.gd (bad trait id, unknown memory tag), test_dialogue_lola_memory.gd (greeting before/after offer_help; trait and memory changed; debug label shows both), test_debug_panel.gd update.

## Godot APIs to verify
OptionButton `add_item`/`item_selected` signal and focus behavior; `snappedf` or float formatting via `"%.2f" %`; Dictionary.duplicate(true) for lazy seed; clampf.

## Risks
Lazy seeding vs save: seed must not overwrite saved values. Stub lists exist in two places (evaluator + validator) plus demo script. Decay floating error near 0.0 (use <= min_weight + epsilon? keep exact compare, test it).

## Open questions (add to open-questions.md)
1. Decay granularity: per day (rate/7 on each day_changed) or once per 7 days? needs.json decays per hour tick; plan defaults to prorated daily.
2. `add_memory` s.18.4 has only {npc, tag}: default `weight` (s.4 examples use 3 and 1) and `public`? Optional payload fields allowed?
3. What makes a schedule block "public"? No location/block field exists; avoidance gated until defined.
4. Which Lola trait and amount for helping the store (plan suggests trusting +0.1)?
5. NPCs without `traits` (4 others): default value for npc_trait checks (0.0? fail?) and should they get traits now?
6. Memory weight units: integer-ish 1..3 (s.4) vs 0..1? Affects decay balance.
7. Duplicate add_memory of same tag: refresh weight/day, stack, or ignore?
8. `dialogue_nervous_variant`/`sarcastic_variant`: how dialogue variants consume modifiers (new condition key e.g. `npc_modifier`?) — not in condition language; not implemented this step.
