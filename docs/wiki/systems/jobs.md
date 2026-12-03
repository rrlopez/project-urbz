# Spec card: jobs

## Purpose
Career tracks with ranks, pay, performance and faction lean — how the player earns and climbs, and another set of options into the narrative web (never a mandatory grind or locked door).

## Data files and schema sections
Job schema at data-templates section 18 (job-track portion) — OPEN: file missing (see open-questions.md). Starter tracks table below is verified from design brief 6A.4 directly.

## Rules and numbers
- Each job: location, shift schedule, pay, boss NPC, work actions, skill XP, random work events with choices, a performance meter.
- Performance (0-100, updated per shift) depends on: skill levels, stats, needs state (tired/hungry lowers it — see systems/needs.md), punctuality, work-event choices, boss's opinion.
- Promotions need: sustained performance, minimum skills, a relationship with the boss, and an open vacancy (vacancy system — see systems/npc-schedules.md "Appearing and disappearing").
- One main job + one gig slot at a time (time is the limiting resource).
- Pay feeds rent, food, debts, project costs; payday events matter (see systems/clock-calendar.md day_type = payday).
- Economy ties: if `economic_health` drops, hours are cut, stalls close, jobs vanish; city improvement creates new jobs (see systems/city-state.md, batch 7).
- Every job leans toward a faction and shapes Trust or Influence (see systems/reputation.md) — e.g. developer's office raises Influence but may cost Resident standing; clinic volunteering raises Trust, pays little.
- Conflict-of-interest events: player may be asked to act against other loyalties (hide a document, join an eviction survey); refusal can mean demotion/firing, compliance has consequences elsewhere.
- Firing, quitting, promotion are remembered by NPCs via memory tags on boss/coworkers (see systems/npc-traits-memory.md) and can change their routines/traits.
- The job itself is an interactive loop (short mini-actions: cook orders, sort fish, drive routes, answer calls, take photos) with skill-based improvement and funny customers, not a progress bar.
- Starter career tracks (entry → mid → top, faction lean, endgame role):
  - Food service: Dishwasher (Lucero's) → Cook → Stall partner/owner — Residents/Business — Business owner
  - Market: Porter → Vendor → Vendors' Assoc. officer — Residents — Barangay leader/organizer
  - Transport: Tricycle helper → Driver → Union organizer — Residents/Machine — Organizer/fixer
  - Port: Fish-port sorter → Broker's assistant → Broker — Business/Machine — Fixer/business owner
  - BPO: Call-center agent → Team lead → Operations manager — Business — Business owner
  - Health: Clinic volunteer → Barangay health worker → Health coordinator — Residents/Civil society — Organizer/councilor
  - Media: Radio intern → Host/reporter → Producer/editor — Media — Journalist
  - Campus: Copy-shop clerk → Campus paper staff → Editor — Media/Civil society — Journalist
  - Politics: Campaign errand runner → Campaign staff → Coordinator/chief of staff — Machine — Councilor/mayor/fixer
  - Developer: Office clerk (Vergara Land) → Community-relations officer → Project manager — Business — Fixer/business owner
  - Gigs (any time): deliveries, errands, tutoring, odd jobs; better gigs via skills; no track.

## Interfaces
- GameState: current main job, current gig, performance per job (TBD fields).
- Uses: vacancy system (npc-schedules), faction/trust effects (reputation), skill checks (stats-skills).
- Functions: TBD.

## Required tests
- Performance correctly weights skill/stat/needs/punctuality/boss-opinion inputs (pending exact weighting, OPEN).
- Promotion blocked without open vacancy even if performance/skills/relationship are met.
- Firing/quitting sets a memory tag on the boss NPC.

## Source refs
- docs/design/UGNAYAN_design_brief.md section 6A.4
- docs/design/UGNAYAN_data_templates.md section 18 — MISSING, see open-questions.md
