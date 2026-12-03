# Spec card: needs

## Purpose
Six needs keep every day grounded and gate actions (e.g. cannot organize a rally on an empty stomach). Decay over time, refilled by actions, visible in HUD.

## Data files and schema sections
`/data/rules/needs.json`, schema at data-templates section 11 — OPEN: `docs/design/UGNAYAN_data_templates.md` is missing from docs/design (flagged in open-questions.md). Exact fields, decay numbers and critical thresholds cannot be copied until it is supplied.

## Rules and numbers
- Six needs (design brief 6.1, prompt sequence Step 5): hunger, energy, hygiene, fun, social, peace (peace of mind — stress from debts and deadlines).
- Needs decay per game hour (prompt sequence Step 5). OPEN: exact decay rate per need — not specified outside the missing data template.
- HUD shows a bar per need.
- Actions change needs through the shared effect language (data templates sections 1, 2, 18.4 — OPEN, same missing file).
- Critical state: visual warning + a gameplay consequence (example given: slower walking when energy is critical). OPEN: critical threshold value and other needs' consequences not specified.
- Placeholder objects confirmed to hook into needs: eating, sleeping, showering, TV, fetching water.

## Interfaces
- Autoload/system: TBD (not yet created).
- EventBus signals: TBD (likely `need_changed`, `need_critical`).
- Functions: TBD.

## Required tests
- Bars fall over time at the correct decay rate (pending OPEN numbers).
- Actions refill the correct need(s) via effects.
- Critical state triggers the visual warning and its consequence.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6.1
- docs/design/UGNAYAN_prompt_sequence.md Prompt 5 (Needs system)
- docs/design/UGNAYAN_data_templates.md section 11 — MISSING, see open-questions.md
