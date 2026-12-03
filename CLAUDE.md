# UGNAYAN: Project Memory

2.5D story-driven city life sim in Godot 4 (GDScript). Fictional Philippine city Santa Luningning. Original IP only.

## Source of truth (priority order)
1. docs/design/*.md (approved design; edits need the user's OK)
2. docs/wiki/decisions/ (ADRs) and docs/wiki/systems/ (spec cards distilled from the design)
3. Existing code and data
If something is not specified, DO NOT invent it. Add a question to docs/wiki/open-questions.md and ask.

## Navigation (read only what you need)
@docs/wiki/index.md
@docs/wiki/status.md
Use spec cards (docs/wiki/systems/<system>.md) first. Open full design docs only when a card is missing: grep, then read only the relevant section.

## Hard rules
- No hallucinated APIs. Godot/GDScript/addon calls must be verified (skill: verify-api). Verified facts live in docs/reference/.
- Nothing is "done" until `bash tools/check_all.sh` passes. Report the summary line, not full logs.
- Content (NPCs, quests, dialogue, items, schedules, jobs, skills, culture refs) lives in /data JSON following docs/design/UGNAYAN_data_templates.md. Never hardcode it.
- Controls: direct movement, keyboard (WASD/arrows) or controller. Use InputMap action names only. Every menu is focus-navigable.
- Original IP only. No names, art, UI, music or sounds from existing games. Fictional people and brands only.
- Log every external or AI-generated asset in ASSETS.md (skill: log-asset).
- One step at a time. No unrelated refactors. No features outside the current step.
- Be concise: no recaps, no restating the task.

## Workflow
/start-step N, then plan (architect), approve, implement (implementer), review (reviewer), then /finish-step N. Details: docs/wiki/workflow.md
Verified commands: docs/reference/commands.md
