# Spec card: jobs

## Purpose
Career tracks with ranks, pay, performance and faction lean — how the player earns and climbs, and another set of options into the narrative web (never a mandatory grind or locked door).

## Data files and schema sections
`/data/jobs/<track>.json`, schema at data-templates section 18.7: `track`, `boss_npc`, `location`, `faction_lean`, `economy_link` (`var`, `hire_threshold`, `hours_cut_below`), `ranks` (array of `{ id, rank, requires, shift, pay_per_shift, skill_xp_per_shift, need_cost_per_shift, work_actions, per_shift_effects, promotion_from, promotion_rules: { min_avg_performance, over_shifts, needs_vacancy }, on_promote }`), `performance` (`base: 50`, `per_shift_modifiers`, `boss_opinion_weight: 0.2`), `work_events` (chance-based, with `choices`/`check`), `conflicts_of_interest`, `on_fired`, `on_promote`. Vacancy system `/data/rules/vacancies.json` (section 13): `when_vacant_for_days`, `fill_from`, `select_by`. Job-wide rules `/data/jobs/rules.json` (18.7): `max_main_jobs: 1`, `max_gigs: 1`. Gigs: `/data/jobs/gigs/<id>.json` — pay, duration, skill XP, requirements, no ranks.

## Rules and numbers
- Each job: location, shift schedule, pay, boss NPC, work actions, skill XP, random work events with choices, a performance meter 0-100 updated per shift.
- Performance modifiers (18.7 example): `stat_bonus` per point, `skill_bonus` per level, `-15` if energy `< 30`, `-8` if hunger `< 20`, `-10` if late today; `boss_opinion_weight: 0.2`.
- Promotion needs: sustained performance (`min_avg_performance`, `over_shifts`), minimum skills, a relationship with the boss, and `needs_vacancy: true` resolved by the vacancy system (section 13) — the player competes with an NPC candidate.
- One main job + one gig slot at a time (`max_main_jobs: 1`, `max_gigs: 1`).
- Pay feeds rent, food, debts, project costs; payday events matter (see systems/clock-calendar.md day_type = payday).
- Economy ties: `economic_health` below `hire_threshold` cuts hours (`hours_cut_below`); city improvement opens jobs (see systems/city-state.md).
- Every job leans toward a faction and shapes Trust or Influence via `faction_lean` and `per_shift_effects` (see systems/reputation.md).
- `conflicts_of_interest` events: player may be asked to act against other loyalties; refusal can mean demotion/firing, compliance has consequences elsewhere.
- Firing/quitting fire `on_fired`/`on_quit` effects, typically a memory tag on the boss/coworker (see systems/npc-traits-memory.md) and can change their routines/traits.
- Starter career tracks (design brief 6A.4): food service, market, transport, port, BPO, health, media, campus, politics, developer, plus gigs. The slice only needs `food_service` and one gig (section 18.7).

## Interfaces
- GameState: current main job, current gig, `performance` + `recent_shifts` per job, `days_employed`, `history` (per 18.9 player save shape).
- Uses: vacancy system (section 13), faction/trust effects (reputation), skill checks (stats-skills).
- Functions: TBD.

## Required tests
- Performance correctly weights the 18.7 per_shift_modifiers (skill/stat/needs/punctuality) plus `boss_opinion_weight`.
- Promotion blocked without open vacancy even if performance/skills/relationship are met.
- Firing/quitting sets a memory tag on the boss NPC via `on_fired`/`on_quit`.
- `economic_health` dropping below `hire_threshold` cuts hours per `economy_link`.

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 13 (vacancies), 18.7 (jobs/gigs/rules)
- docs/design/UGNAYAN_design_brief.md section 6A.4
