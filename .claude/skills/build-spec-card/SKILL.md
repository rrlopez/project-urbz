---
name: build-spec-card
description: Distill a system from the design docs into a short spec card in docs/wiki/systems/. Invoke as /build-spec-card <system>.
---
System: $ARGUMENTS (examples: input-controls, needs, clock-calendar, reputation, kuwaderno, npc-schedules, npc-traits-memory, dialogue, quests-webs, stats-skills, jobs, culture-refs, world-streaming, interiors, collectibles, save-load, city-state)
1. Grep docs/design for the relevant sections and read only those.
2. Write docs/wiki/systems/<system>.md, max 60 lines, with: Purpose; Data files and schema sections; Rules and numbers copied exactly; Interfaces (signals, autoloads, functions: "TBD" until implemented); Required tests; Source refs (file and section).
3. Facts only. Unknowns are marked OPEN and added to docs/wiki/open-questions.md. Never invent numbers.
4. Add a one-line entry to docs/wiki/index.md.
