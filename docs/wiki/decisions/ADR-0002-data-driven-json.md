# ADR-0002: Data-driven JSON content with a condition/effect engine

## Context
NPCs, quests, dialogue, items, schedules, jobs, skills and culture refs must be authorable and auditable without code changes, per the design brief and data templates.

## Decision
All content lives in /data as JSON, following docs/design/UGNAYAN_data_templates.md, read through a DataRegistry at runtime. Game logic conditions/effects use the shared condition/effect language (templates sections 1-2), never bespoke code per quest.

## Consequences
Content changes don't require script edits. A validator (tools/validate_data.py) enforces parse correctness and unique IDs now, schema/reference checks later. Never hardcode content in GDScript.
