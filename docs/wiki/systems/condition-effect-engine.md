# Spec card: condition-effect-engine

## Purpose
Shared ConditionEvaluator and EffectRunner used by all gameplay systems (dialogue, quests, schedules, jobs, needs, cultural refs) so content JSON can express logic without new code per feature.

## Data files and schema sections
Defined in `docs/design/UGNAYAN_data_templates.md` sections 1 (conditions), 2 (effects), 16 (implementation notes) — OPEN: file is missing from docs/design (see open-questions.md). No condition/effect key names, nesting syntax or field shapes can be copied until supplied.

## Rules and numbers
- Condition nesting: must support `all`/`any`/`not` combinators (prompt sequence Step 6). Exact leaf condition keys: OPEN (missing file).
- Effect keys known to exist from other prompts (used by stats/skills work, Step 14): `stat_gte`, `skill_gte`, `has_perk`, `has_title`, `check` (conditions); `add_skill_xp`, `add_stat`, `add_growth_points`, `add_perk`, `add_title` (effects). Full list otherwise OPEN.
- Effects for systems not yet built (quests, NPC states) must stub with a clear log message instead of failing (Step 6).
- GameState holds: flags, trust, influence, faction standings, city variables, inventory (Step 6).
- Checks are soft/seeded dice: score = skill level + half the linked stat + situational modifiers; shown to the player as Risky/Even/Likely/Safe (design brief 6A.3).
- Thresholds are hard requirements (e.g. "needs Bureaucracy 3").
- Fail-forward is mandatory on every check: failure changes the outcome (partial clue, new debt, suspicion, rumor), never dead-ends; retry needs time or a higher score (design brief 6A.3).
- No single-skill gates on main-story goals: 2+ skill/stat routes plus 1 no-requirement route per goal (equal-weight rule, design brief 6A.3 / section 7).

## Interfaces
- Autoload: `ConditionEvaluator`, `EffectRunner` (TBD — not yet created).
- GameState: TBD fields per above (flags, trust, influence, faction standings, city variables, inventory).
- Functions: TBD.

## Required tests
- At least 15 sample conditions and effects, PASS/FAIL printed to console (Step 6 requirement).
- all/any/not nesting cases.
- Stub effects log clearly instead of erroring when their target system doesn't exist yet.

## Source refs
- docs/design/UGNAYAN_prompt_sequence.md Prompt 6 (Condition and effect engine), Step 14 reference
- docs/design/UGNAYAN_design_brief.md section 6A.3
- docs/design/UGNAYAN_data_templates.md sections 1, 2, 16 — MISSING, see open-questions.md
