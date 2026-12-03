# Spec card: dialogue

## Purpose
Node-based dialogue with conditioned variants, choices with requires/effects, localized text, and ambient barks — the main way players talk to NPCs and trigger consequences.

## Data files and schema sections
Dialogue schema at data-templates section 7 — OPEN: file missing (see open-questions.md). Text keys live in `/data/text/en.json` (inline fallback allowed, prompt sequence Step 10).

## Rules and numbers
- Talk by walking up to an NPC and pressing interact — same highlight/prompt system as objects (see systems/input-controls.md).
- Node-based structure; variants gated by conditions (ConditionEvaluator — see systems/condition-effect-engine.md).
- Choices have `requires` (condition) and `effects` (EffectRunner). Can check traits and memory tags (see systems/npc-traits-memory.md).
- Dialogue UI: speaker name, text, choice buttons.
- Barks: short ambient lines above NPCs, triggered by conditions, with cooldowns (prompt sequence Step 10). Exact cooldown values: OPEN.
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
- Ambient barks appear and respect their cooldown.
- Variant with an unmet condition does not show; met condition does.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 10 (Dialogue system)
- docs/design/UGNAYAN_design_brief.md section 10 (Dialogue and Humor Guide)
- .claude/rules/narrative-writing.md
- docs/design/UGNAYAN_data_templates.md section 7 — MISSING, see open-questions.md
