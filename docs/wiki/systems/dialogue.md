# Spec card: dialogue

## Purpose
Node-based dialogue with conditioned variants, choices with requires/effects, localized text, and ambient barks — the main way players talk to NPCs and trigger consequences.

## Data files and schema sections
`/data/dialogue/<id>.json`, schema at data-templates section 7:
```json
{ "id": "lola_pacing_intro", "speaker": "lola_pacing", "start": "greeting",
  "nodes": { "greeting": { "variants": [
      { "when": { "not_flag": "met_lola" }, "text_key": "lola.intro.first", "next": "debt_talk" },
      { "when": {}, "text_key": "lola.greet.default", "next": "menu" } ] },
    "menu": { "text_key": "lola.menu", "choices": [
      { "text_key": "pc.ask_work", "next": "work" },
      { "text_key": "pc.leave", "end": true } ] } } }
```
Barks, `/data/dialogue/barks/<npc>.json` (section 7): `{ "npc", "barks": [ { "when": <condition>, "lines": [...], "cooldown_min": n } ] }` — cooldown is authored per bark entry, not a single global value. Localization in `/data/text/en.json`.

## Rules and numbers
- Talk by walking up to an NPC and pressing interact — same highlight/prompt system as objects (see systems/input-controls.md).
- Node-based structure; `variants` gated by `when` conditions, evaluated in order, matching the ConditionEvaluator (see systems/condition-effect-engine.md).
- Choices have `requires` (condition) and `effects` (EffectRunner); `next` points to another node or `end: true`. Can check traits and memory tags (see systems/npc-traits-memory.md).
- A choice may carry an optional `choice_id` (Step 13 Decision 2): picking it emits `EventBus.quest_choice_made(choice_id)` in addition to running `effects`, so a quest node's `choice` objective (systems/quests-webs.md) can react without depending on dialogue content directly.
- A node or variant may carry an optional `speaker` override (Step 21 readability pass) for just that line: `"narrator"` shows the localized "Narrator" label instead of an NPC's `display_name`; any other value must resolve against `/data/npcs`. Falls back to the dialogue's top-level `speaker` when omitted.
- Dialogue UI: speaker name, text, choice buttons.
- Barks: short ambient lines above NPCs, triggered by `when` conditions, each with its own `cooldown_min` (section 7, e.g. 30-60 min in worked examples).
- Dialogue choices on keyboard: number keys 1-4, reserved for this use only while a dialogue is open (ADR-0010); face buttons on controller.
- Tone (`.claude/rules/narrative-writing.md`, design brief section 10): humor from character not random jokes; alternate laughs and tension; Taglish/regional language with subtitle option and glossary for terms like utang na loob, barangay.
- Demonstration case (Step 10): intro dialogue for Lola Pacing and Jun-Jun, sample voice warm/sarcastic/funny, one choice sets a flag, one choice changes a relationship value.

## Interfaces
- Autoload `DialogueRunner` (scripts/dialogue/dialogue_runner.gd): `start(dialogue_id)`, `choose(index)`, `continue_dialogue()`, `end()`. Locks player input (group `"player"` on PlayerController) and pauses GameClock while open, restoring the prior pause state on end. `cancel` ends from any node, not just `end: true`. Wires choice `requires`/conditions through `ConditionEvaluator` and `effects` through `EffectRunner`; `relationship_delta` remains `EffectRunner`'s pre-existing stub until Step 12.
- Autoload `BarkDirector` (scripts/dialogue/bark_director.gd): per-minute, picks a bark for each active-district NPC via `BarkLogic` + `GameState.next_roll()`, emits `EventBus.npc_bark(npc_id, text_key)`; `NpcDirector` shows it via `NpcCharacter.show_bark()` (~4s, Label3D).
- Pure logic: `DialogueLogic` (scripts/dialogue/dialogue_logic.gd) `resolve_node()`/`visible_choices()`/`resolve_text()`; `BarkLogic` (scripts/dialogue/bark_logic.gd) `pick_bark()`/`is_ready()` — both static, matcher/callable injected like `ScheduleResolver`.
- NPC talk entry point: `TalkArea` (scripts/npc/talk_area.gd, Area3D child of the NPC scene, group `interactable_npc`) → `interaction_detector.gd` emits `EventBus.npc_talk_requested(npc_id)` instead of the action-list path; ignored while `DialogueRunner.is_open`.
- UI: `scripts/ui/dialogue_box.gd` + `scenes/ui/dialogue_box.tscn` — speaker/text/choice buttons, focus-navigable; choices also take keyboard 1-4 (InputMap `dialogue_choice_1..4`) and controller X/Y/LB/RB while open (no permanent rebind).
- Localization: `/data/text/en.json`.
- Data: `DataRegistry` routes `dialogue/barks/*` to its own `barks` type (avoids id collision with `dialogue`). Schema validated in both `tools/validate_data.py` and `DataValidator`.
- EventBus signals: `npc_talk_requested`, `dialogue_started`, `dialogue_line_shown`, `dialogue_choice_made`, `dialogue_ended`, `npc_bark`, `quest_choice_made` (choices with a `choice_id`, Step 13).

## Required tests
- Can talk to both demo NPCs (Lola Pacing, Jun-Jun); choices appear and apply their effects (flag set, relationship change).
- Ambient barks appear and respect their per-bark `cooldown_min`.
- Variant with an unmet `when` condition does not show; the first matching variant wins.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 7 (dialogue, barks, localization)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 10 (Dialogue system)
- docs/design/UGNAYAN_design_brief.md section 10 (Dialogue and Humor Guide)
- .claude/rules/narrative-writing.md
