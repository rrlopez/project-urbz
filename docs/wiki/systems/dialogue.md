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
- Dialogue UI: speaker name, text, choice buttons.
- Barks: short ambient lines above NPCs, triggered by `when` conditions, each with its own `cooldown_min` (section 7, e.g. 30-60 min in worked examples).
- Dialogue choices on keyboard: number keys 1-4, reserved for this use only while a dialogue is open (ADR-0010); face buttons on controller.
- Tone (`.claude/rules/narrative-writing.md`, design brief section 10): humor from character not random jokes; alternate laughs and tension; Taglish/regional language with subtitle option and glossary for terms like utang na loob, barangay.
- Demonstration case (Step 10): intro dialogue for Lola Pacing and Jun-Jun, sample voice warm/sarcastic/funny, one choice sets a flag, one choice changes a relationship value.

## Interfaces
- System: dialogue runner (TBD name) — not yet created.
- Localization: `/data/text/en.json`.
- Uses: `ConditionEvaluator`, `EffectRunner`.
- Functions: TBD.

## Required tests
- Can talk to both demo NPCs (Lola Pacing, Jun-Jun); choices appear and apply their effects (flag set, relationship change).
- Ambient barks appear and respect their per-bark `cooldown_min`.
- Variant with an unmet `when` condition does not show; the first matching variant wins.

## Source refs
- docs/design/UGNAYAN_data_templates.md section 7 (dialogue, barks, localization)
- docs/design/UGNAYAN_prompt_sequence.md Prompt 10 (Dialogue system)
- docs/design/UGNAYAN_design_brief.md section 10 (Dialogue and Humor Guide)
- .claude/rules/narrative-writing.md
