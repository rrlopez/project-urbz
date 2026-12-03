# Spec card: needs

## Purpose
Six needs keep every day grounded and gate actions (e.g. cannot organize a rally on an empty stomach). Decay over time, refilled by actions, visible in HUD.

## Data files and schema sections
`/data/rules/needs.json`, schema at data-templates section 11:

```json
{ "needs": [
  { "id": "hunger", "start": 70, "decay_per_hour": 4, "critical": 15 },
  { "id": "energy", "start": 80, "decay_per_hour": 3, "critical": 10 },
  { "id": "hygiene", "start": 75, "decay_per_hour": 2, "critical": 15 },
  { "id": "fun", "start": 60, "decay_per_hour": 2, "critical": 10 },
  { "id": "social", "start": 60, "decay_per_hour": 2, "critical": 10 },
  { "id": "peace", "start": 70, "decay_per_hour": 1, "critical": 20,
    "drivers": ["open_debts", "active_timers", "being_followed"] }
] }
```

`/data/objects/<id>.json` action example (section 11): actions have `duration_min` and a `needs` array of `{ "need": id, "amount": n }` deltas, e.g. `fetch_water` gives hygiene +5. Item `effects_on_use` (section 10) use the same `need_delta` effect, e.g. `pandesal_bag`: hunger +25, peace +2.

## Rules and numbers
- Six needs: hunger, energy, hygiene, fun, social, peace (peace = stress from debts/timers/being followed, see `drivers`).
- Each need has a starting value, `decay_per_hour`, and a `critical` threshold (table above, section 11).
- HUD shows a bar per need.
- Actions/items change needs via the `need_delta` effect (shared effect language, sections 1, 2).
- Critical state: visual warning + gameplay consequence. Exact per-need consequence beyond the example (slower walking when energy is critical) is OPEN — add to open-questions.md.
- Placeholder objects confirmed to hook into needs: eating, sleeping, showering, TV, fetching water (water pump = `fetch_water`).

## Interfaces
- Autoload/system: TBD (not yet created).
- EventBus signals: TBD (likely `need_changed`, `need_critical`).
- Functions: TBD.

## Required tests
- Each need decays at its `decay_per_hour` rate.
- `need_delta` effects (from items/object actions) refill the correct need(s).
- Need below `critical` triggers the visual warning (and energy's walk-speed consequence).

## Source refs
- docs/design/UGNAYAN_data_templates.md section 11 (needs.json, object actions, item effects_on_use)
- docs/design/UGNAYAN_design_brief.md section 6.1
- docs/design/UGNAYAN_prompt_sequence.md Prompt 5 (Needs system)
