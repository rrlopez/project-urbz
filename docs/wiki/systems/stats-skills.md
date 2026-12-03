# Spec card: stats-skills

## Purpose
Progression layer below jobs: six core stats say who the character is, ~17 skills say what they've learned, perks build identity. No global player level — progress shows through stats, skills, perks, job rank, titles, home upgrades and reputation.

## Data files and schema sections
Skill/perk definitions at data-templates section 18 (18.1-18.5, 18.8, stats/skills part of 18.9) — OPEN: file missing (see open-questions.md). Numbers below are verified from design brief 6A/6A.1/6A.2 directly.

## Rules and numbers
- Six stats, 1-10, Filipino names (English in tooltips): Sipag (Diligence), Diskarte (Resourcefulness), Pakikisama (Rapport), Talino (Wit), Tapang (Courage), Tibay (Resilience). Each has a listed gameplay use (design brief 6A.1 table).
- Character creation: baseline 2 in each stat, +2 to the stat matching the starting trait (Masipag→Sipag, Palakaibigan→Pakikisama, Matalino→Talino, Matapang→Tapang), plus 4 free points.
- Growth Points: earned from skill milestones (levels 3, 6, 9), job promotions, major quests; spent in the Kuwaderno's Sarili tab (see systems/kuwaderno.md). Expected total by story end ≈34 of a possible 60 — players specialize, not max everything.
- Stats shown in dialogue/choices as readable tags, e.g. `[Diskarte 5] Find a workaround`.
- ~17 skills, 0-10 (Novice 0-2, Apprentice 3-4, Skilled 5-6, Expert 7-8, Master 9-10), each with a linked stat that speeds XP:
  - Daily life: Cooking (Pagluluto), Repairs (Kumpuni), Haggling (Tawad), Driving (Pagmamaneho)
  - Social: Persuasion (Pakiusap), Performance (Aliw), Organizing (Pag-oorganisa), Tsismis
  - Work: Customer Service (Serbisyo), Bookkeeping (Pagtutuos), Tech (Kompyuter), Fishing (Pangingisda), First Aid (Unang Lunas)
  - Civic/investigation: Investigation (Imbestiga), Bureaucracy (Papeles), Media (Pagsulat at Brodkast), Disaster Prep (Paghahanda)
- Learning sources: practice (XP with diminishing returns per day), mentors (named: Dante-cooking, Sol-first aid, Ka Dencio-organizing, Aiko-tech, Ate Weng-media, Tess-bureaucracy; cost time/pesos/favor/debt + min relationship; **required past level 6**), books/manuals/recipes (collectibles/shop items), observation (watching NPC routines), classes (Kampus Row evening courses). Optional skill rust over long disuse, off by default.
- Skills unlock actions/recipes, dialogue options and quest routes (checks/thresholds), passive bonuses, and perks at milestones. Example perks: Cooking 5 *Lutong Bahay*, Haggling 3 *Suki Eyes*, Investigation 5 *Connect the Dots*, Organizing 6 *Kapit-Bisig*, Bureaucracy 4 *Alam ang Daan*, First Aid 5 *Una ang Tao*.
- Condition/effect keys confirmed in use (prompt sequence, stats/skills step): `stat_gte`, `skill_gte`, `has_perk`, `has_title`, `check` / `add_skill_xp`, `add_stat`, `add_growth_points`, `add_perk`, `add_title`.
- Connections: Needs reduce performance/check scores (Tibay slows decay) — see systems/needs.md. Mentors/bosses are NPCs with their own data — see systems/npc-schedules.md. Quest checks create route variants — see systems/quests-webs.md. Culture skills (Haggling, Tsismis) get Pinoy Notes — see systems/culture-refs.md.

## Interfaces
- GameState/PlayerStats: six stat values, skill levels + XP, Growth Points balance, perks, titles (TBD exact fields).
- Effects/conditions: `stat_gte`, `skill_gte`, `has_perk`, `has_title`, `check`, `add_skill_xp`, `add_stat`, `add_growth_points`, `add_perk`, `add_title` (part of EffectRunner/ConditionEvaluator, see systems/condition-effect-engine.md).
- Functions: TBD.

## Required tests
- Character creation applies baseline + trait bonus + free points correctly.
- Skill XP gain has diminishing returns within a day.
- Mentor requirement enforced above skill level 6.
- Growth Points earned at skill levels 3/6/9 and spendable in Sarili tab.

## Source refs
- docs/design/UGNAYAN_design_brief.md sections 6A, 6A.1, 6A.2, 6A.6
- docs/design/UGNAYAN_prompt_sequence.md (stats/skills/perks step, after Prompt 12)
- docs/design/UGNAYAN_data_templates.md section 18 — MISSING, see open-questions.md
