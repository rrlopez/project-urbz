---
name: add-npc
description: Add or edit an NPC (data, schedules, dialogue stub, barks). Invoke as /add-npc <id>.
---
NPC: $ARGUMENTS
1. Read docs/wiki/systems/npc-schedules.md, npc-traits-memory.md, and the NPC entry in docs/design/UGNAYAN_design_brief.md section 9 (grep the name).
2. Delegate to `data-author`: create data/npcs/<id>.json, schedules, dialogue and barks stubs, and text keys, from the templates.
3. Delegate to `lore-keeper` for consistency. Run `python3 tools/validate_data.py`.
4. Report in under 8 lines.
