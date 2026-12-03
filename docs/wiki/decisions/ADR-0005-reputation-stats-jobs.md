# ADR-0005: Dual reputation (Trust and Influence) plus stats, skills and jobs

## Context
The design brief tracks two separate reputation axes (Trust, Influence), six stats (Sipag, Diskarte, Pakikisama, Talino, Tapang, Tibay), ~17 skills, and job tracks with promotions.

## Decision
Model Trust and Influence as independent GameState values gating districts/routes. Stats (1-10) grow only via Growth Points spent in the Kuwaderno. Skills (0-10) grow via use/milestones and each has a linked stat. Jobs are data-driven tracks with a vacancy/promotion system.

## Consequences
GameState holds flags, trust, influence, faction standings, stats, skills, city variables, inventory. Spec cards (reputation, stats-skills, jobs) define exact numbers before code is written — never invent thresholds.
