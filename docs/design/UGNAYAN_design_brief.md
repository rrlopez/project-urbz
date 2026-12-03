# UGNAYAN (working title): Design Brief for AI-Assisted Development

> Purpose: give a coding AI the full context of the game so it can build it step by step. Read all of it before writing code. Build in small, testable increments, and ask before making large architectural changes.

---

## 1. Project Summary

- **Genre:** story-driven city life sim (needs, context-sensitive interactions, jobs, relationships) with a branching "web" narrative, mystery and suspense.
- **Setting:** *Santa Luningning* ("Luning"), a **fictional** Philippine coastal megacity. Focus on social and political issues (housing and displacement, patronage and corruption, class divide, labor, disasters, media and misinformation).
- **Tone:** humorous, warm, quick-witted dialogue with real stakes. Teleserye drama, barangay comedy, bayanihan spirit. Show consequences, never lecture. Humor targets power, not poor people.
- **Goal:** release commercially on Steam.
- **Core fantasy:** "I came from nothing and helped decide what this city became."
- **Ending model:** no win/lose. The ending is the **state of the city** the player's choices produced, then a sandbox continues.

## 2. Hard Constraints

1. **Original IP only.** Do not use names, characters, locations, art, UI layouts, music or sounds from any existing game (including similar life sims). Everything in this brief is original. Keep a "feel" similar to classic life sims (needs, interactions, rep progression) but never copy specific assets or branding.
2. **No real people, politicians, parties or brands** in the game. All names are fictional.
3. **Assets:** code is AI-assisted. Art, animation and audio should come from properly licensed packs, commissions or the developer's own work. Steam requires disclosure of AI-generated content, so track the source and license of every asset in an `ASSETS.md`.
4. **Data-driven design.** NPCs, quests, dialogue, items, schedules and events live in data files (JSON or Godot Resources), not hardcoded. Adding content must not require new code.
5. **Scope discipline.** Build the vertical slice first (Section 11). Do not build all districts up front.

## 3. Technical Direction

- **Engine (recommended):** Godot 4.x, GDScript. (Alternative: Unity.) Confirm before starting.
- **Visuals: 2.5D.** 3D low-poly stylized assets with an **orthographic fixed-angle camera** and a painted/cel-shaded look. Warm tropical palette, hand-painted signage, Filipino street-art details. Must have its own identity.
- **Rendering method: Compatibility** (GLES3/WebGL2, `gl_compatibility`), project-wide — required for web export and sufficient for the cel-shaded look via custom shaders (see ADR-0011). The web build is a vertical-slice-only demo, not the full open world.
- **Controls:** direct character control with **keyboard (WASD or arrow keys) or a controller**, with the mouse optional for UI. See Section 3A.
- **Navigation:** the player is a CharacterBody3D moved directly; NavigationRegion3D / navmesh is used for NPC pathing (and optional auto-walk to a target).
- **Dialogue / narrative:** use a dialogue tool such as Dialogic or Yarn Spinner-style scripts, with variables from the game state.
- **Save system:** serialize world state (NPC states, reputation, city variables, quest flags, Kuwaderno) to JSON.
- **Steam later:** GodotSteam for achievements and cloud saves. Do not add until the core loop works.

Suggested project structure:

```
/project
  /data
    npcs/*.json
    schedules/*.json
    quests/*.json
    dialogue/*
    items/*.json
    events/*.json
    city_state.json
  /scenes
    /districts
    /characters
    /objects
    /ui
  /scripts
    /core        (game_state, event_bus, save_load, clock)
    /systems     (needs, reputation, kuwaderno, npc_manager, schedule, quest_runner, city_state)
    /ai          (npc_brain, pathing)
  /assets
  ASSETS.md
```

## 3A. Controls and Input

**Goal:** the whole game must be fully playable with **keyboard only**, **controller only**, or keyboard plus mouse. Mouse is optional, never required.

**Movement model:** direct control of the character. Input is **camera-relative** (up on the stick or W moves "away from the camera" on screen) and works with the fixed angled orthographic camera. Run is a modifier, and movement speeds are tuned for the stylized game scale (walk about 3.5 m/s, run about 6 m/s).

| Action | Keyboard | Controller (Xbox-style layout) |
|---|---|---|
| Move | W A S D or arrow keys | Left stick or D-pad |
| Run (hold) | Left Shift | Right trigger |
| Interact / confirm | E (also Enter) | A (south button) |
| Cancel / back | Esc or Backspace | B (east button) |
| Open action menu on a target | E, then choose | A, then choose |
| Talk or secondary action | F | X (west button) |
| Kuwaderno | K or Tab | Y (north button) |
| World map | M | Select / View |
| Pause menu | Esc | Start / Menu |
| Quick-use or switch tab | Q / R | Left / right bumper |
| Camera zoom | Mouse wheel, Z / X | Right stick up / down |
| Camera nudge (optional, small look-ahead) | Hold Alt + move mouse | Right stick left / right |
| Photo mode | P | D-pad down |
| Time pause/resume | Space | D-pad up |
| Time speed, slower / faster | - / = | D-pad left / right |

**Interaction model (context-sensitive, no point-and-click required):**
- The game finds the **nearest valid interactable** or NPC in front of the player within a short radius and **highlights it** (outline plus a floating prompt showing the correct button glyph).
- Pressing interact either performs the **default action** (for example, talk or use) or opens a short **action list** for objects with several actions. The list is fully navigable with stick/D-pad or W/S and confirm.
- Actions that need walking (go to the sink and wash) use a short **auto-walk** only if the target is far; otherwise the player simply performs actions when close.
- Optional **hold-to-confirm** for risky actions (for example, handing over the Kuwaderno page to Atty. Matibag).
- Dialogue choices use up/down plus confirm, number keys 1-4 on keyboard (dialogue only), and face buttons on controller.

**UI and accessibility requirements:**
- **Every menu is focus-navigable** (Godot Control focus with focus neighbors), including the Kuwaderno, dialogue, shop, job and skill screens.
- Show **context-aware glyphs**: keyboard keys or controller buttons depending on the last-used device, and swap instantly when the device changes.
- **Rebindable keys and buttons** through Godot's InputMap with a settings screen, and saved to a config file.
- **Controller support details:** radial dead zones, adjustable sensitivity, vibration on/off, Steam Input compatibility, and Steam Deck friendly layout (readable text size, no tiny buttons).
- **Mouse (optional):** hovering highlights and clicking works in menus; an optional **click-to-move** setting can be added later but is off by default.
- Accessibility: hold-vs-toggle options for run, larger text, colorblind-safe highlights, reduce screen shake, and subtitle size.
- Input names live in the InputMap (for example `move_up`, `move_down`, `move_left`, `move_right`, `run`, `interact`, `secondary`, `cancel`, `notebook`, `map`, `pause`, `zoom_in`, `zoom_out`, `photo_mode`, `time_toggle`, `time_slower`, `time_faster`), never hardcoded key codes in scripts.

**Gameplay effects of direct control:**
- Chunk streaming (world layout file) can follow the player's real position and velocity for smoother prefetching.
- Stealth, chases, delivery routes, crowds, and the typhoon night all benefit from real movement.
- NPCs still use the navmesh and schedules; player collision with NPCs should be soft (gentle push or slide).

## 4. Story Overview

**Protagonist** (customizable name, look, gender): a newcomer from fictional **Dulang Island, Hilagang Tabon**, whose family's fishing and seaweed livelihood was wrecked by a typhoon. They arrive in Santa Luningning at the invitation of **Tita Nena**, who has vanished owing money. They find her **Kuwaderno** (a notebook ledger of favors and secrets). Starting traits (pick one): Masipag (hard-working), Palakaibigan (friendly), Matalino (clever), Matapang (bold). Each starting trait gives +2 to a matching stat (Sipag, Pakikisama, Talino, Tapang); see Section 6A.

**Central mystery:** Tita Nena, a bookkeeper in the mayor's patronage network, discovered that money for the river **embankment** (flood control) was diverted through ghost contractors tied to the fixer Atty. Matibag. She copied evidence into the Kuwaderno and went into hiding (she is at the Seafarers' Chapel in Daungan under Sister Agnes's protection). Possible twists: some Kuwaderno pages were rewritten by someone else, and Tita Nena may have helped build the scheme before trying to stop it.

**Parallel pressure:** *Bagong Look*, a reclamation megaproject by developer Vergara Land, would displace Tabing-Ilog and Daungan. Orange marks appear on houses.

**Structure:**
- **Prologue:** arrival, first debt to Lola Pacing, discover the Kuwaderno.
- **Act 1 (Arrival, ~3-4 in-game months):** survive, first job, learn the favor economy, first clues. Climax: **the Barangay Meeting** at the leaking basketball court.
- **Act 2 (Rise, ~4-5 months):** unlock districts via Trust or Influence, find Tita Nena, decide what to do with the evidence (leak it, bargain, give to a politician, sell it, share with the community, or hold as leverage), the Vergara relocation offer, the Fiesta.
- **Act 3 (Crisis, ~2-3 months):** election season collides with **Typhoon Ligaya**. Campaign, storm preparation, a playable night of landfall, then election day.
- **Endgame:** the Living City sandbox. Recurring elections, new typhoons and projects based on city state.

**City-state endings:** Bayan Reborn (community-led resilience), The Machine Renewed (patronage continues), Reform from Within, Glass City (Bagong Look wins), Broken City, Quiet Victory (neighbors run the city). Player end roles: barangay leader, fixer, councilor or mayor, journalist, business owner, organizer, or trusted neighbor.

## 5. World: Districts (unlock via Trust OR Influence)

| # | District | Feel | Key locations |
|---|----------|------|---------------|
| 1 | **Barangay Tabing-Ilog** (Act 1 home) | Dense riverside community | Tita Nena's room above Lola Pacing's sari-sari store, the Poso (water pump), basketball court and barangay hall, the Embankment, tricycle terminal |
| 2 | **Palengke Row** | Public market | Lucero's Carinderia, Vendors' Association office, Night Market Alley |
| 3 | **Daungan** | Old port and fish port | Fish Port Auction Hall, Santo Nino Seafarers' Chapel, Remittance Row, the Breakwater |
| 4 | **Kampus Row** | University belt | Univ. ng Santa Luningning, copy shop, Radyo Ilog 96.7 station |
| 5 | **Poblacion** | Civic center | City Hall, Plaza Kapitolyo, Cathedral, Hall of Records |
| 6 | **Kristal Central** | Business district | Meridian Tower BPO floor, Skybridge Mall, Vergara Land HQ |
| 7 | **Villa Esperanza and Bagong Look** | Gated elite village and reclamation project | Dinner-party deal venues, model city, fake promenade |

City slogan on billboards: **"Maliwanag ang Bukas!"** (while half the streetlights are broken). Geography: river Ilog Dalisay runs north to south through the city; poor neighborhoods on the banks, rich on high ground, new towers offshore.

**Calendar (one in-game year, tunable):** Jan-Mar arrival (dry), Apr-May fiesta, Jun-Oct rainy/typhoon season, Oct-Nov election, then endgame loop.

## 6. Core Systems

### 6.1 Needs
Hunger, energy, hygiene, fun, social, and **peace of mind** (stress from debts and deadlines). Needs keep every day grounded and tie into actions (e.g., you cannot organize a rally on an empty stomach).

### 6.2 Dual Reputation
- **Community Trust:** gained by helping neighbors, showing up, keeping promises. Unlocks community projects, mutual aid, protests, volunteer networks, grassroots district access.
- **Influence:** gained by connections, favors, money, offices. Unlocks permits, contracts, appointments, campaign machinery, elite spaces.
- The two feed and fight each other (influence can fund projects but gaining it dishonestly costs trust; trust wins elections but office forces compromise).
- **Faction standing (5 groups):** Residents (Samahang Ilog), The Machine (Ang Pamilya), Business, Media, Church and Civil Society. The same action is judged differently by each group.

### 6.3 The Kuwaderno (signature mechanic)
Tita Nena's notebook, presented as a **case board** UI (pages pinned, strings connecting clues). Tracks:
- Debts: who owes you, whom you owe (utang na loob), promises with deadlines
- Evidence pages about the embankment fraud (collectible, can be forged or altered)
- NPC relationship notes and story threads
- Open favors and active quests

Debts can be spent, forgiven, traded or used as leverage. Calling in or ignoring a debt changes NPC behavior.

### 6.4 City State Variables (must be visible in the world)
Housing security, flood readiness, corruption level, community cohesion, economic health, information climate. Examples of visible change: cleaner streets, new towers, demolition notices, murals, closed stalls, repaired drainage.

### 6.5 Rumors and Media
Rumors spread through gossip, radio and social media. The player can start, stop or correct them. Media NPCs (Ate Weng on Radyo Ilog, vlogger Bimbo, student journalist Nico) act as channels with different reach and reliability.

## 6A. Character Stats, Skills and Job Progression

**Goal:** give the player a sense of *growing into the city*. Stats say who you are, skills say what you have learned, jobs say how you earn and climb. All three open **options** in the narrative web; none of them may become a mandatory grind or a single locked door.

**How the layers differ**

| Layer | Changes how | Scale | Purpose |
|---|---|---|---|
| **Traits** (the starting pick) | Fixed at start | 1 choice | Flavor and a small head start in one stat |
| **Stats** | Slowly, by spending Growth Points | 1-10 | Your character's core capabilities |
| **Skills** | By practice, lessons, jobs and mentors | 0-10 each | Concrete know-how (cooking, haggling, investigation...) |
| **Perks** | Chosen at skill milestones | Many | Build identity, unique abilities |
| **Jobs** | By performance and promotions | Ranks per track | Income, access, faction ties, endgame roles |
| **Trust / Influence** | By choices and deeds | 0-100 each | Social and political standing (Section 6.2) |
| **Needs and mood** | Constantly | 0-100 | Temporary modifiers to performance |

There is **no global player level**. Progress is shown through stats, skills, perks, job rank, titles, home upgrades and reputation, so the character feels shaped by what they did.

### 6A.1 The six stats (Filipino names, English in tooltips)

| Stat | Meaning | Used for |
|---|---|---|
| **Sipag** (Diligence) | Hard work and stamina | Work speed and performance, longer shifts, lower energy cost |
| **Diskarte** (Resourcefulness) | Street smarts and improvisation | Shortcut options, haggling prices, workarounds, better "Bahala Na" odds |
| **Pakikisama** (Rapport) | Getting along with people | Relationship gains, group events, suki discounts, rally turnout |
| **Talino** (Wit) | Intelligence and learning | Skill XP rate, clue linking, reading documents, spotting forgeries |
| **Tapang** (Courage) | Nerve under pressure | Confrontations, crowds, speaking up, resisting intimidation, whistleblowing |
| **Tibay** (Resilience) | Endurance and recovery | Slower needs decay, illness and stress resistance, night shifts, storm survival |

- **Range:** 1-10. **Start:** baseline 2 in each, **+2** in the stat matching the starting trait (Masipag to Sipag, Palakaibigan to Pakikisama, Matalino to Talino, Matapang to Tapang), plus **4 free points** at character creation.
- **Growth Points:** earned from skill milestones (levels 3, 6, 9), job promotions and major quests, then spent in the Kuwaderno's **Sarili (Self)** tab. Expected total by the end of the main story is about 34 of a possible 60, so players **specialize** rather than max everything.
- **Display:** stats appear in dialogue and choices as readable tags, for example **[Diskarte 5] Find a workaround**.

### 6A.2 Skills (about 17, grouped)

Skills go **0-10** (Novice 0-2, Apprentice 3-4, Skilled 5-6, Expert 7-8, Master 9-10). Each skill has a **linked stat** that speeds XP gain.

- **Daily life:** Cooking (Pagluluto), Repairs (Kumpuni), Haggling (Tawad), Driving (Pagmamaneho: tricycle, jeepney)
- **Social:** Persuasion (Pakiusap), Performance (Aliw: karaoke, entertaining), Organizing (Pag-oorganisa), Tsismis (gossip and information gathering)
- **Work:** Customer Service (Serbisyo), Bookkeeping (Pagtutuos), Tech (Kompyuter), Fishing (Pangingisda), First Aid (Unang Lunas)
- **Civic and investigation:** Investigation (Imbestiga), Bureaucracy (Papeles), Media (Pagsulat at Brodkast), Disaster Prep (Paghahanda)

**How skills are learned**
- **Practice:** using the skill in actions, jobs and mini-activities gives XP. Diminishing returns apply within a day (full XP for the first few actions, reduced after) to prevent grinding.
- **Mentors:** NPCs teach (Dante: cooking, Sol: first aid, Ka Dencio: organizing, Aiko: tech, Ate Weng: media, Tess: bureaucracy). Lessons cost time and sometimes pesos, a favor or a debt, and need a minimum relationship. **Past level 6, a mentor is required.**
- **Books, manuals and recipes:** collectibles and shop items that grant XP or unlock recipes and techniques.
- **Observation:** watching NPCs at work during their routines gives small XP, rewarding players who learn schedules.
- **Classes:** evening courses at Kampus Row.
- **Optional rust:** very unused skills may lose a little XP over a long time. Off by default; test in playtests.

**What skills do**
- **Unlock actions and recipes** (cooking dishes, repair jobs, permit shortcuts).
- **Unlock dialogue options and quest routes** via skill checks and thresholds (see rules below).
- **Passive bonuses** (better prices, faster work, extra clue detail).
- **Perks** chosen at milestones (examples: Cooking 5 *Lutong Bahay*: your meals also raise relationships; Haggling 3 *Suki Eyes*: vendors treat you as a regular sooner; Investigation 5 *Connect the Dots*: the Kuwaderno suggests links between clues; Organizing 6 *Kapit-Bisig*: group events succeed more easily; Bureaucracy 4 *Alam ang Daan*: shows the shortest permit route; First Aid 5 *Una ang Tao*: fewer casualties in flood events).

### 6A.3 Checks, thresholds and fail-forward (design rules)

- **Thresholds (hard requirements)** are used for access: "needs Bureaucracy 3 to read this form".
- **Checks (soft, seeded dice)** are used for outcomes: score = skill level + half the linked stat + situational modifiers; the chance is shown to the player as a label (Risky, Even, Likely, Safe).
- **Fail-forward:** failure never dead-ends the story. It changes the outcome: a clue is partial, a debt is created, someone gets suspicious, a rumor starts. A retry needs time to pass or a higher score.
- **No single-skill gates for the main story.** Every goal in the narrative web must be reachable by at least two different skill or stat routes **and** one route that needs none (relationships, favors or Influence). This keeps the **equal-weight rule** from Section 7 intact.
- **Skills should add flavor and variety to dialogue**, including funny failures and funny successes.

### 6A.4 Jobs and career progression

Jobs are **career tracks** with ranks. Each job has a location, a shift schedule, pay, a boss NPC, work actions, skill XP, random work events with choices, and a **performance** meter.

**Performance** (0-100, updated per shift) depends on: skill levels, stats, needs state (tired or hungry lowers it), punctuality, choices during work events, and the boss's opinion of you. Promotions need sustained performance, minimum skills, a relationship with the boss, and an **open vacancy** (this uses the existing vacancy system, so the world has to make room).

**Job and income rules**
- One **main job** and one **gig** slot at a time (time is the limiting resource).
- **Pay** feeds rent, food, debts and project costs. **Payday** events matter.
- **Economy ties:** if `economic_health` drops, hours are cut, stalls close and jobs vanish; if the city improves, new jobs appear.
- **Faction pull:** every job leans toward a faction and shapes Trust or Influence, so careers carry moral weight. Working for the developer's office raises Influence but may cost standing with residents; clinic volunteering raises Trust but pays little.
- **Conflict of interest events:** the player may be asked to do something against their other loyalties (hide a document, join an eviction survey). Refusal can mean demotion or firing; compliance has consequences elsewhere.
- **Firing, quitting and promotion** are remembered by NPCs (memory tags on the boss and coworkers) and can change routines and traits.
- **Doing the job** is an interactive loop, not a progress bar: short mini-actions (cook orders, sort fish, drive routes, answer calls, take photos) with skill-based improvement and funny customers.

**Starter career tracks**

| Track | Entry job | Mid | Top | Faction lean | Leads toward endgame role |
|---|---|---|---|---|---|
| **Food service** | Dishwasher at Lucero's | Cook | Stall partner or owner | Residents, Business | Business owner |
| **Market** | Porter | Vendor | Vendors' Association officer | Residents | Barangay leader, organizer |
| **Transport** | Tricycle helper | Driver | Union organizer | Residents, Machine | Organizer, fixer |
| **Port** | Fish-port sorter | Broker's assistant | Broker | Business, Machine | Fixer, business owner |
| **BPO** | Call-center agent | Team lead | Operations manager | Business | Business owner |
| **Health** | Clinic volunteer | Barangay health worker | Health coordinator | Residents, Civil society | Organizer, councilor |
| **Media** | Radio intern | Host or reporter | Producer or editor | Media | Journalist |
| **Campus** | Copy-shop clerk | Campus paper staff | Editor | Media, Civil society | Journalist |
| **Politics** | Campaign errand runner | Campaign staff | Coordinator or chief of staff | Machine | Councilor, mayor, fixer |
| **Developer** | Office clerk (Vergara Land) | Community-relations officer | Project manager | Business | Fixer, business owner |
| **Gigs** (any time) | Deliveries, errands, tutoring, odd jobs | Better gigs via skills | n/a | Varies | n/a |

### 6A.5 Starting archetypes (optional presets)

Use these as suggested builds at character creation, not locked classes:
- **The Hustler:** Diskarte and Pakikisama, haggling and tsismis
- **The Organizer:** Tapang and Pakikisama, organizing and persuasion
- **The Sleuth:** Talino and Diskarte, investigation and bureaucracy
- **The Worker:** Sipag and Tibay, cooking, driving or fishing

### 6A.6 Connections to other systems

- **Needs:** low energy, hunger or peace temporarily reduce performance and check scores; Tibay slows the decay.
- **NPCs:** mentors, bosses and coworkers have skills, jobs and routines in the NPC data; job changes alter schedules; hiring and firing use the vacancy system.
- **Quest web:** skill checks and thresholds create shortcut or longcut variants (a different clue, tension or laugh per route).
- **Culture:** skills like Haggling and Tsismis get Pinoy Notes (Tawad, suki, tsismis).
- **Collectibles:** recipes, manuals and photos feed skills; mini-activities train them.
- **Open world:** jobs and classes are placed in districts, so commuting, schedules and the jeepney matter.
- **Endgame:** job track and skills influence which roles are available at the end.

## 7. Narrative Web Structure (paths with shortcuts and longcuts)

- The story is a **graph of nodes**, not a straight line. Each node is a scene, quest or discovery.
- **Hubs** are big set pieces everyone passes through (Barangay Meeting, Fiesta, Landfall). Between hubs there is a **web of about 5-8 nodes with several entrances**. This prevents uncontrolled branching.
- **Shortcut:** faster, riskier, leaves a debt or a secret. **Longcut:** slower, gains relationships and clues. **Side door:** an odd route (often comedic) that reveals a clue.
- **Equal-weight rule:** every route must deliver **one mystery clue, one suspense beat and one laugh**. Shortcuts swap content, they do not skip it (shortcut = more tension, fewer clues; longcut = more discovery, less tension).
- **Mystery design:** each mystery has at least two clue types (document, person, object, rumor) so it is solvable through different exploration. Ticking clocks (demolition countdowns), being followed, possible liars and dramatic irony supply suspense.
- Smaller mysteries: why certain houses are marked orange, a midnight caller on Radyo Ilog who knows too much, a sealed room in the Hall of Records, why the plaza fountain was shut off.

**Example node, "Get a barangay clearance":**
- Shortcut: Atty. Matibag's office stamps it in a day, but the player sees their name already on a list they never signed.
- Longcut: do clinic and chair-setting favors, and Sol shows a ledger page that does not match official numbers.
- Side door: Jun-Jun leads to a clerk who sells stamps by the piece (comedy plus a clue about where the stamps come from).

**Node data sketch:**

```json
{
  "id": "clearance_shortcut_matibag",
  "type": "quest_node",
  "district": "tabing_ilog",
  "requires": { "flags": ["met_kapitan_gar"], "min_influence": 1 },
  "gives": { "influence": 2, "debts": [{"to": "matibag", "size": "medium"}] },
  "clue": "name_on_list",
  "suspense": "followed_after_visit",
  "comedy": "stamp_pad_runs_dry",
  "unlocks": ["barangay_clearance", "node_followup_list"]
}
```

## 8. Living NPC System

### 8.1 Routines
- Each NPC has **schedule blocks** (time, location, activity, mood) keyed by day type: weekday, weekend, payday, fiesta, typhoon warning, election week.
- Needs and personality modify schedules (a tired Aiko skips the market; gossipy Lola Pacing sits at the poso when there is news).
- Performance: simulate in detail only NPCs near the player; approximate others with "likely location" tables.
- Players can learn schedules and exploit them (favors, eavesdropping, ambushes, sneaking).

```json
{
  "id": "lola_pacing",
  "traits": { "trusting": 0.6, "bitter": 0.2, "hopeful": 0.5, "afraid": 0.3, "loyal": 0.9 },
  "schedules": {
    "weekday": [
      {"from": "05:30", "to": "08:00", "location": "sari_sari_store", "activity": "open_store"},
      {"from": "08:00", "to": "09:00", "location": "poso", "activity": "gossip"},
      {"from": "09:00", "to": "18:00", "location": "sari_sari_store", "activity": "tend_store"}
    ]
  },
  "schedule_overrides": [
    {"if": "store_saved_from_demolition", "add_block": {"from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open"}}
  ]
}
```

### 8.2 Player-driven change
Use **trigger-and-effect rules**, not hand-scripted exceptions. Examples: save Lola's store, she opens late and gives discounts. Expose Kapitan Gar, his routine shifts away from the hall and his rival's people move in. Ignore a flooded block, residents leave and the poso queue shrinks.

### 8.3 Traits
Each NPC has 3-5 traits on a spectrum (trusting, bitter, hopeful, afraid, loyal). Events nudge them. Traits affect dialogue options, jokes, routines and what they will risk for the player. Show changes visually (posture, outfit, decor).

### 8.4 Appearing and disappearing
- **Temporary:** hospitalized after the flood, hiding, overseas work for a season. They return changed.
- **Relocated:** evicted or moved to a resettlement site. They can be visited in another district; their old stall is replaced.
- **Permanent:** leaves the city, arrested, or dies in the storm. Rare, tied to major choices, and always acknowledged by others (empty chair, radio memorial, changed street).
- **Arrivals:** new migrants after a typhoon, a replacement vendor, a reporter when a scandal breaks, developer staff when Bagong Look advances.
- **Vacancy system:** every role (store owner, clinic nurse, fixer) can be refilled by a new NPC with different traits.

### 8.5 NPC memory
NPCs remember what the player did: who they helped, betrayed, or said things about in public. Memory feeds dialogue, jobs, gossip, routines and endings.

### 8.6 Discoverable QoL NPCs (outside the main web)
Found by exploring, following routines, or doing small favors. Each unlocks a convenience:
- **Jeepney Barker:** fast travel stops between districts
- **Night Market Fence:** buy and sell odd items, occasional rumors
- **Retired Tanod:** shows NPC schedules on the map once trusted
- **Tailor Auntie:** outfit changes, disguise to avoid recognition
- **Retired Teacher:** faster skill learning, tutoring job
- **Stray-Cat Lady:** reveals hidden shortcuts and safe spots
- **Sampaguita Seller:** pocket notice board that tracks open favors (a QoL wrapper around the Kuwaderno)

Some appear only under conditions (rainy Tuesdays at the bridge, after a certain radio rumor).

### 8.7 Side quests (small, human, funny)
Short quests where NPCs tackle small problems. Design rule: **2-3 solutions, one clue or reveal, one joke each**. Results can change NPC routines, traits and reputation without gating the main plot.
- **Bullying:** a kid is pushed around near the court. Options: talk to the bully and learn their story (hungry household, older-gang influence), involve a teacher or adult, organize older kids, or make it worse by picking a side. Result changes kids' behavior and who hangs out at the court. Handle with nuance and no graphic content.
- Others: neighbor wall dispute, stray dog menace, exam-cheating rumor, lost remittance, overcharged tenant, an elderly person who cannot reach the clinic, karaoke feud, missing goat on fiesta eve.

## 9. Main NPC Roster (all fictional)

Each has a want, a secret, memory of the player, and gameplay roles.

**Home and family (Tabing-Ilog)**
- **Tita Nena (Filomena Baluyot), 52:** the missing aunt and bookkeeper. Note says "Don't trust anyone who is too nice." Hiding in Daungan.
- **Lola Pacing (Pacita Dimagiba), 74:** landlady, sari-sari store owner, runs the credit book (a social obligation network). Tutor for the favor system.
- **Jun-Jun (Junior Pacheco), 11:** errand runner and informant. Wants to stay in school. His family is in the demolition path.

**Community (Samahang Ilog)**
- **Ka Dencio (Dencio Ramos), 66:** veteran organizer, principled, exhausted. Secret: once sold out an earlier community.
- **Marisol "Sol" Camacho, 29:** barangay health worker, pragmatic organizer. Unlocks mutual aid, health and disaster prep.
- **Kuya Bong (Bonifacio Mallari), 41:** tricycle union leader. Secret: union is in debt to the machine.

**Political machine (Ang Pamilya)**
- **Mayor Honorio "Onor" Salcedo, 63:** charismatic, builds real things while running a patronage empire. Term-limited.
- **Atty. Rex Matibag, 48:** polite fixer, shadow antagonist. Offers attractive shortcuts. Believes he keeps the city functioning.
- **Kapitan Edgar "Gar" Dimaculangan, 57:** barangay captain and gatekeeper of clearances and aid.
- **Councilor Divina Salcedo-Lim, 39:** reformist niece running for mayor. Secret: knew about the diverted funds.

**Business and work**
- **Cecilia Vergara, 55:** developer CEO who sincerely believes Bagong Look is needed for climate survival, though it costs the poor.
- **Dante Lucero, 45:** carinderia owner and first employer, squeezed by rent and unofficial fees.
- **Aiko Manansala, 27:** burned-out, sarcastic BPO team leader, gateway to Kristal Central.

**Media**
- **Ate Weng (Rowena Pascual), 50:** Radyo Ilog host, comfort plus quiet investigation.
- **Bimbo Galang, 24:** viral vlogger, can boost or wreck the player's profile.
- **Nico Sarmiento, 21:** idealistic student journalist, needs documents and protection.

**Neutral ground**
- **Sister Agnes Bautista, 60:** shelter keeper, protects Tita Nena, brokers between enemies.
- **Engr. Tess Aguinaldo, 44:** city engineer who knows the embankment used substandard materials.
- **Kiko Estacio, 23:** rival newcomer who arrives the same week, mirrors the player's opposite choices.

## 10. Dialogue and Humor Guide

- Humor comes from **character**, not random jokes: Lola Pacing's credit-book guilt trips, the Mayor's weaponized birthday greetings, Aiko's night-shift sarcasm.
- Running gags: the slogan "Maliwanag ang Bukas!" over a dead streetlight.
- Alternate laughs and tension; a joke should often break the mood just before a reveal.
- Taglish and light regional language, with subtitle option and gentle in-game glossary for terms like *utang na loob* and *barangay*.
- Use short **barks** (one-liners) for ambient life and reserve full scenes for key moments.
- Sample voice:
  > **Lola Pacing:** "Your aunt owes me 4,200 pesos. You owe me a hello. Which one are we starting with?"

## 10A. Cultural Texture: Filipino References (Design Section)

**Goal:** sprinkle Philippine culture throughout the world in ways that are witty, never lecture-y, and **catchable by a foreign player without explanation**.

### Core principle: every reference works twice
1. **Layer one is universal.** It reads from the screen alone (visual gag, body language, sound, simple mechanic). A foreigner laughs or understands without knowing it is Filipino.
2. **Layer two is local.** A Filipino player gets the deeper joke, and a curious foreigner can unlock a short explanation (a "Pinoy Note") in the Kuwaderno.

### Guardrails
- No real brands, real politicians, real parties or real tragedies. Everything is fictional.
- Aim jokes at **power, bureaucracy and situations**, not at poor people or regions.
- Avoid stereotypes. Have Filipino writers and playtesters from different regions and classes review the references.
- Explain in-world first (NPC reaction), in the notebook second. Never stop gameplay for a lecture.
- Prefer pictograms, body language, sound and simple mechanics so jokes survive translation.

### A. Visual and ambient gags (no explanation needed)
- **Tangled overhead power lines** with a cat sleeping on them, and a lineman who sighs whenever he looks up.
- **The slipper of authority:** when Lola Pacing is angry a slipper appears in her hand as a warning icon.
- **Sachet economy:** the sari-sari store sells everything in tiny single-use packs; players who can't afford the big bottle can afford a sachet. This teaches the economy through play.
- **Pointing with lips:** NPCs point with their lips, with the subtitle "(points with lips)".
- **Sign comedy:** store and wall signs with funny house rules (for example "No credit today. Come back tomorrow." and "No peeing here. There is CCTV. There is also a ghost.").
- **Politician's name on everything:** the mayor's name and smiling face appear on trash bins, benches, a water pump and a single patched pothole. A hidden collectible set rewards finding the most absurd placements. Clear satire of patronage that anyone can read.
- **Ambient audio schedule:** a rooster at 3 AM, a neighbor singing the same love song badly at 11 PM every night, tricycle engines, radio jingles.

### B. References as gameplay
- **Bahala na button:** a one-time gamble action (come what may) that resolves randomly with funny outcomes. Represents fatalistic optimism.
- **Suki system:** regular customers get discounts and extra scoops. Plugs into the favor and debt system.
- **Mano po:** touching an elder's hand to the forehead gives a small relationship bonus and unlocks respectful dialogue variants.
- **Pasalubong:** people expect small gifts when you return from a trip. Travel creates a small social obligation.
- **Jeepney fare-passing mini-game:** passengers pass coins forward hand to hand ("Bayad po!") and the change returns the same way.
- **Bayanihan house move:** during a demolition or flood event the community can lift a small house on bamboo poles and carry it to safety, as a cooperative group event whose success depends on Trust, cohesion and participants.
- **Filipino time:** events start late. The invitation says 7:00 PM, a joke clock says "Filipino time: 8:15", and arriving exactly on time can trigger funny "you're early" dialogue.
- **Typhoon escalation:** NPC reactions escalate by warning level (kids still go to school at the lowest levels, everyone is calm because they've seen it all at higher ones). A radio "no classes!" announcement triggers cheers.
- **Superstitions:** Lola warns against sweeping at night and similar; ignoring them may cause small, funny consequences.
- **Tabi-tabi po:** a prompt to say "excuse me" to unseen spirits when passing certain trees, with a tiny reward or a spooky gag.

### C. Dialogue and storytelling
- **Everyone is a Tito or Tita:** any older stranger is addressed that way; running gag with a character who is somehow related to everyone.
- **Fictional teleserye on every TV:** a soap opera whose plot secretly mirrors the main story. Big reveals can use the dramatic triple-zoom with sting sound and slap.
- **"Did you eat?" as greeting:** care expressed through food; rice is always involved.
- **Hugot lines:** heartbreak one-liners painted on the backs of tricycles and jeepneys, written as tiny sad stand-up bits.
- **The Ber months:** from September the city starts decorating for Christmas, and someone complains it is much too early.
- **Ribbon-cutting syndrome:** grand openings with giant scissors for projects that never finish (the dead plaza fountain is the first example).

### D. Discoverability: "Pinoy Notes"
- Each noticed reference unlocks a short **Pinoy Note** in the Kuwaderno (one or two funny sentences explaining it).
- Pinoy Notes are collectibles with set rewards (see data templates, section 17).
- A foreigner who ignores the notes can still enjoy the world. A curious one gets a "how the city works" bonus layer.

### E. Density targets and implementation rules
- About **3-5 references per district**, plus a few anchor set pieces: jeepney fare pass, bayanihan house move, teleserye running gag, politician-name satire.
- Every reference gets a `cultural_ref` ID and tag in the data (see data templates section 17) so coverage per district can be checked and discoveries tracked.
- Mix types: at least one ambient gag, one mechanic and one dialogue gag per district.
- Do not let references repeat too often; use cooldowns and variants.
- Keep real-world words in authentic spelling with subtitle options; do not translate everything.

## 11. Build Plan (what to implement first)

**Vertical slice goal:** prove the core loop is fun in 30-45 minutes.

1. **Project setup:** 2.5D orthographic camera, direct WASD and controller movement, InputMap actions, navmesh for NPCs, one placeholder character (colored shapes are fine).
2. **Needs and objects:** needs bars, 4-5 interactive objects (fridge/food, bed, shower, TV, water pump) with context-sensitive prompts and action lists.
3. **Clock and day cycle:** time of day, day types, a basic calendar.
4. **NPC framework:** data-driven NPCs with schedules, traits and memory flags. Start with 5 NPCs: Lola Pacing, Jun-Jun, Kapitan Gar, Sol, Ka Dencio.
5. **Dual reputation and Kuwaderno:** Trust, Influence, debts and clues, with a simple UI.
6. **Dialogue and quest runner:** node-based, with variables and conditions.
7. **Story slice:** arrival to the Barangay Meeting in Tabing-Ilog, with at least 3 different outcomes based on player behavior.
8. **Living-world proof:** one routine change, one NPC disappearance and one arrival working end to end, plus 2 discoverable QoL NPCs and 2 side quests (including the bullying one).
9. **Save/load.**
10. Only then: more districts, factions, elections, the typhoon sequence.

**Test criteria:** can a new player understand the loop without explanation, do they want to keep playing, and do they remember a favor or choice afterward?

## 12. Instructions for the Coding AI

- Work in **small steps** and explain what each step does. After each, tell me how to test it.
- Prefer **simple, readable code** with comments. Use signals/event bus for decoupling.
- **Never hardcode content.** If you add an NPC, quest or item, it belongs in a data file.
- Keep placeholder art simple and clearly marked, and log every external asset in `ASSETS.md` with license.
- Do not invent real-world names, brands or politicians. Do not copy any existing game's names, assets or UI.
- When something is ambiguous, ask one short question rather than guessing big decisions.
- Flag performance risks (NPC counts, navmesh size, draw calls) early.

## 13. Open Decisions

1. Final game title and city name (check trademarks and Steam).
2. Final art style details (cel-shaded vs painterly) and palette.
3. Voice approach: full voice, partial, or text with sound bites.
4. Tone dial: lighter satire vs heavier drama.
5. Engine confirmation (Godot 4 recommended).
6. Legal review for IP and content before publishing, and Filipino writers/consultants for dialogue, humor and cultural accuracy.
7. Final list of anchor cultural set pieces (Section 10A) and how many Pinoy Notes to ship in the first release.
8. Final skill list, stat balance (Growth Point sources and totals), and whether skill rust is enabled (Section 6A).
