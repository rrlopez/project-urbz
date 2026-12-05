# UGNAYAN: Vibe-Coding Prompt Sequence

> How to use: paste **Prompt 0** first (with both reference files attached or pasted). Then paste the prompts **one at a time, in order**. After each one, run the **Test** checklist before moving on. If a test fails, paste the error or describe what you see and ask the AI to fix it before continuing. Do not skip ahead.

**Files to give the AI at the start:**
- `UGNAYAN_design_brief.md`
- `UGNAYAN_data_templates.md`

**Tips that save time**
- Commit to Git after every passing step (`git init` once, then commit each time).
- If the AI starts changing many files at once, say: "Stop. Only change what this step needs."
- If you get stuck in a bug loop, start a new chat, paste the two reference files, paste the current file tree, and describe the bug.
- Keep placeholder art ugly on purpose (capsules and boxes). Art comes later.

---

## Prompt 0: Context and ground rules (paste once)

```
You are my game development partner. We are building a 2.5D story-driven city life sim called UGNAYAN in Godot 4 (GDScript). I have attached two reference files: the design brief and the data templates. Read both fully.

Ground rules:
1. Work in small steps. Do only what the current prompt asks.
2. After each step, tell me exactly how to run and test it, and what I should see.
3. All content (NPCs, quests, dialogue, items, schedules) must live in JSON data files that follow the data templates. Never hardcode content in scripts.
4. Use simple, readable GDScript with comments. Use a global event bus (autoload) for signals.
5. Do not copy names, art or UI from any existing game. Use simple placeholder shapes for art.
6. If something is ambiguous, ask me ONE short question instead of guessing big decisions.
7. Log any external asset in ASSETS.md.
8. Keep a CHANGELOG.md with one line per step.

First, confirm you understand by summarizing the game in 5 sentences and proposing the folder structure. Do not write code yet.
```

**Test:** the summary matches your vision, and the folder structure resembles the one in the brief. Reply "approved" or correct it.

---

## Prompt 1: Project setup and camera

```
Step 1: Create the Godot 4 project skeleton using the agreed folder structure. Set up:
- Autoload scripts: EventBus, GameState (empty for now)
- A test district scene "tabing_ilog_test" with a flat ground plane, a few box buildings, and basic lighting
- An orthographic fixed-angle camera that gives a 2.5D look (about 45 degrees), which smoothly follows the player, with zoom in/out limits (no free panning needed)
- A placeholder player character (capsule) placed in the scene

Give me exact instructions to open and run the project.
```

**Test:** you can run the scene, see the angled orthographic view, and zoom the camera while it follows the player capsule.

---

## Prompt 2: Player movement (keyboard and controller) and InputMap

```
Step 2: Implement direct player control. Requirements:
- Define all actions in Godot's InputMap (names: move_up, move_down, move_left, move_right, run, interact, secondary, cancel, notebook, map, pause, zoom_in, zoom_out, photo_mode, time_toggle), with defaults for keyboard (WASD and arrow keys) and controller (left stick, D-pad, A/B/X/Y, bumpers, triggers, Start/Select), as listed in design brief section 3A
- Player is a CharacterBody3D with camera-relative movement for the fixed angled orthographic camera, smooth acceleration and deceleration, walk and run speeds from a config file, and gravity/slope handling
- Soft collision with props and NPCs (slide along walls, no sticking)
- Controller dead zones and analog movement speed
- A small input-device manager autoload that detects the last-used device (keyboard/mouse vs controller) and emits a signal so UI glyphs can swap later
- Keep the navmesh in the district for NPC pathing; do not use it for player movement

Give me a simple input debug overlay (toggle with F2) showing the current device and active actions.
```

**Test:** you can walk and run with WASD, arrows and a controller stick, movement is relative to the camera on screen, and the debug overlay switches device when you touch a controller.

---

## Prompt 3: Interactables, prompts and action lists

```
Step 3: Create an Interactable component (scene + script) driven by JSON in /data/objects/ as shown in the data templates (section 11). Requirements:
- Detect the nearest valid interactable (and NPC) in front of the player within a short radius, highlight it with an outline, and show a floating prompt with the correct button glyph for the current device (keyboard key or controller button)
- Pressing interact opens a short action list for objects with several actions (navigable with W/S, stick, D-pad, confirm and cancel), or performs the default action directly if there is only one
- Actions run for their duration with a progress bar, with the player locked in place or following simple animations, and then run their effects
- If the target is far, an optional auto-walk moves the player close; otherwise the player just acts when near
- Hold-to-confirm option for actions flagged risky in data
- Everything works with keyboard only, controller only, or mouse hover and click for menus

Create these placeholder objects with JSON: fridge (eat), bed (sleep), shower, TV, water pump (fetch_water). Keep effects simple: print to the console for now.
```

**Test:** walk up to each object, see the highlight and the correct glyph, open the action list with keyboard and with a controller, run an action with the progress bar, and see the console effect.

---

## Prompt 4: Clock, days and calendar

```
Step 4: Implement a game clock autoload. Features:
- Time of day (HH:MM) with adjustable speed (pause, 1x, 2x, 4x)
- Day counter, day of week, day type (weekday/weekend/payday)
- Season by calendar date as in the design brief
- Day/night lighting change (simple sun rotation and color)
- EventBus signals: minute_changed, hour_changed, day_changed, day_type_changed
- A small HUD showing the date, time and speed controls

Also add a debug panel (toggle with F1) with buttons to jump time forward 1 hour or 1 day and to force a day type.
```

**Test:** time advances, lighting changes, speed controls work, and the debug jump works.

---

## Prompt 5: Needs system

```
Step 5: Implement the needs system using /data/rules/needs.json (data templates section 11). Six needs: hunger, energy, hygiene, fun, social, peace. Needs decay per game hour, show bars in the HUD, and actions can change needs through effects. Warn visually when a need is critical, and apply simple consequences (for example, slower walking when energy is critical). Hook up the placeholder objects' actions so eating, sleeping, showering, TV and fetching water change the right needs.
```

**Test:** bars fall over time, actions refill them, critical states show a warning and a consequence.

---

## Prompt 6: Condition and effect engine (important foundation)

```
Step 6: Implement the ConditionEvaluator and EffectRunner described in the data templates (sections 1 and 2) and implementation notes (section 16). Requirements:
- Support all condition keys listed, including all/any/not nesting
- Support all effect keys listed; for ones whose systems do not exist yet (like quests or NPC states), create stubs that log a clear message
- GameState holds flags, trust, influence, faction standings, city variables, inventory
- Write a test scene or script with at least 15 sample conditions and effects, and print PASS/FAIL results to the console

Do not add any new game features in this step.
```

**Test:** all sample tests pass. Ask the AI to explain any failures before continuing.

---

## Prompt 7: Data loader and validator

```
Step 7: Build a DataRegistry autoload that loads all JSON files in /data at startup into dictionaries by type and ID. Build a validator that checks:
- Required fields for each file type from the data templates
- All referenced IDs exist (npcs, locations, items, quests, clues, flags where definable)
- Duplicate IDs
Print clear errors with file name and field. Run the validator on startup in debug builds. Create three tiny sample files to prove it works, and one intentionally broken file I can use to see the error output.
```

**Test:** valid files load, the broken file produces a readable error, and removing the broken file clears it.

---

## Prompt 8: Locations and anchors

```
Step 8: Implement location data per the data templates (section 9). Each location has an ID, a scene or area in the district, and named anchor points (Marker3D). Create a LocationService that, given a location ID and anchor name, returns a world position on the navmesh. Build out the Tabing-Ilog test district with these locations: sari_sari_store, poso, basketball_court, barangay_hall, tricycle_terminal, player_room. Use placeholder box buildings with labels.
```

**Test:** a debug command can teleport the player to any location ID, and anchors land on walkable ground.

---

## Prompt 9: NPC basics and schedules

```
Step 9: Implement NPC characters driven by JSON (data templates section 3). First version:
- NPC scene (capsule with a name label), loaded from /data/npcs/
- Schedule system: given the current time and day type, find the active block and walk the NPC to that location and anchor
- Schedule override support with priority and conditions (use the ConditionEvaluator)
- Only fully simulate NPCs in the active district; others get a cheap "expected location" lookup and snap into place when the player arrives

Create five NPC files: lola_pacing, jun_jun_pacheco, kapitan_gar, sol_camacho, ka_dencio with simple weekday and weekend schedules across the Tabing-Ilog locations. Show the NPC's current activity as floating text above their head (debug toggle).
```

**Test:** NPCs move between locations through the day. Use the time-jump debug tool to check they end up in the right places.

---

## Prompt 10: Dialogue system

```
Step 10: Implement the dialogue system per data templates (section 7). Features:
- Walk up to an NPC and press interact to talk (same highlight and prompt system as objects)
- Node-based dialogue with text keys and a localization file /data/text/en.json (inline fallback allowed)
- Variants with conditions, choices with requires and effects
- A dialogue UI with speaker name, text, and choice buttons
- Barks: short ambient lines above NPCs triggered by conditions with cooldowns

Write a short intro dialogue for Lola Pacing and Jun-Jun using the sample voice: warm, sarcastic and funny. Include one choice that sets a flag and one that changes relationship.
```

**Test:** you can talk to both NPCs, choices appear and apply effects, and ambient barks show up.

---

## Prompt 11: Reputation, factions and Kuwaderno

```
Step 11: Implement Community Trust, Influence, faction standings, debts, promises and clues in GameState, and build the Kuwaderno UI (toggle with K):
- Tabs: Debts, Promises, Clues, People
- Clues displayed as pinned cards on a board with optional connecting strings
- Debt entries show who owes whom and the size
- HUD indicators for Trust and Influence
- Effects add_trust, add_influence, faction_delta, add_debt, add_clue, set promises all work

Add three sample clues and two sample debts via a debug command.
```

**Test:** the debug command populates the notebook, and dialogue choices from Step 10 can add debts and clues that appear in it.

---

## Prompt 12: NPC traits and memory

```
Step 12: Add traits and memory to NPCs per the data templates (section 4):
- Trait values with trait_delta effect
- Trait-driven modifiers (for example, afraid >= 0.7 changes dialogue variant and may avoid public schedule blocks)
- Memory tags with weight, day and public flag, with slow decay
- Dialogue conditions can check traits and memory tags
- A debug view showing an NPC's traits and memories

Demonstrate with Lola Pacing: helping her store should change a trait, add a memory, and change a dialogue greeting.
```

**Test:** perform an action, see a trait and memory change in the debug view, and see different dialogue.

---

## Prompt 13: Quest runner and the first web nodes

```
Step 13: Implement the quest runner for quest nodes, webs and side quests (data templates sections 5 and 6):
- Quest states (locked, available, active, done, failed)
- Objective types: go_to, talk_to, have_item, choice, use_object, wait_until
- Quest log UI (separate tab or inside the Kuwaderno)
- Timers (ticking clocks) with on_expire effects
- Web validation: warn if a goal can only be reached by one route type

Author the "Get a barangay clearance" web with three nodes (shortcut via Matibag's office, longcut via clinic favors, side door via the stamp clerk), each delivering one clue, one suspense beat and one comic beat, as described in the design brief.
```

**Test:** you can complete the clearance through any of the three routes, and each route gives different clues, debts and flags.

---

## Prompt 14: Side quest: bullying at the court

```
Step 14: Author the bullying_court side quest exactly from the data templates (section 6) and make it fully playable. Add NPCs tonyo_bully and teacher_maam_rosario with schedules. Implement all four solutions, the reveal, the ripple effects (changed NPC schedules and traits), and the failure follow-up. Write funny, humane dialogue. Use the equal-weight rule: one clue or reveal and one joke.
```

**Test:** play it at least twice with different solutions and confirm NPC routines and traits change afterward.

---

## Prompt 15: Living world: routines change, disappear, arrive

```
Step 15: Implement NPC lifecycle features:
- NPC states: active, hidden, relocated, gone, with until_flag support
- Life events from the NPC file (data templates section 3)
- spawn_npc and vacancy system (data templates section 13)
- Global world rules evaluated daily with cooldowns and once-only rules
- Visual acknowledgment of absence (for example an empty chair prop or a message from another NPC)

Demonstrate three examples: Lola Pacing hospitalized and returns; Kapitan Gar vanishes after a scandal flag and a replacement shows up; a new migrant family arrives after a debug "typhoon" flag.
```

**Test:** trigger each case with the debug panel and confirm NPCs vanish, return, and appear.

---

## Prompt 16: City state and visible world change

```
Step 16: Implement city state variables from /data/city_state.json (data templates section 12). Add city_delta effects and visual thresholds that swap scene variants: clogged vs cleared drains, orange marks spreading on houses, murals and festival lights, and crowd density changes. Add a small city status panel in the Kuwaderno or HUD that shows the six variables.
```

**Test:** use debug commands to change variables and watch the world visibly change.

---

## Prompt 17: Discoverable QoL NPC and rumors

```
Step 17: Implement discoverable NPC logic and the rumor system:
- Discovery hints, conditional appearance (time, day type, flags) and unlock-on-favor mini quests
- Build Manong Ben the jeepney barker (data templates section 3.1) with working fast travel between three stops
- Rumor system (data templates section 14): rumors spread by gossip, radio and social media; believing a rumor applies its effects; corrections can stop it
- Add three sample rumors, one of which leads to discovering Manong Ben
```

**Test:** hear the rumor, find Manong Ben at the right time, do his favor, and use fast travel.

---

## Prompt 18: The Barangay Meeting (Act 1 climax)

```
Step 18: Implement the scripted event "barangay_meeting" from the data templates (section 13). The event gathers the participants at the basketball court at 19:00 and plays a scene where the player's options depend on Trust, Influence, the residents faction and collected clues. Provide three distinct outcomes (community_resists, deal_brokered, chaos) with different flags and visible consequences afterward (NPC positions, dialogue and city variables). Make the dialogue funny and tense.
```

**Test:** replay from saves to reach each outcome and verify world changes after each.

---

## Prompt 19: Save and load

```
Step 19: Implement save and load using the save data shape in the data templates (section 15). Include version and a migration hook. Save: clock, player, needs, factions, city, flags, quests, NPC states, traits, memories, spawned NPCs, Kuwaderno, timers, rumors, and seeded random state. Add 3 save slots, autosave at the start of each day, and a basic menu. Verify that after loading, schedules, NPC positions and quest states resume correctly.
```

**Test:** save mid-quest, quit, reload, and confirm everything matches, including NPC schedules and rumors.

---

## Prompt 20: Vertical slice polish and playtest pass

```
Step 20: Prepare the vertical slice for playtesting:
- A main menu, pause menu and a short intro scene (arrival, first debt, finding the Kuwaderno)
- A simple tutorial that teaches movement, interaction prompts, needs, the Kuwaderno and routines using in-world prompts
- A bug-report key (F8) that dumps game state and last 50 events to a text file
- An analytics-free local log of which routes players chose
- A checklist of known issues

Then give me a playtest script: what to tell testers, what to watch for, and 8 questions to ask afterward.
```

**Test:** a friend can play from the main menu through the Barangay Meeting without help from you.

---

## Prompt 20B: Mechanics Lab

```
Step 20B: Build the Mechanics Lab from mechanics addendum section F and docs/wiki/mechanics-lab.md: a debug-only overlay (stripped from release builds, opened with a debug InputMap action, every tab focus-navigable) with the tabs listed there. Tabs for systems that do not exist yet show a "not implemented" placeholder and are filled in by the step that adds the system. Add a data-driven scenario runner (data/debug/lab_scenarios.json; propose the shape and add it to the data templates after my OK) that sets up state, runs actions, asserts results, and prints PASS/FAIL to the lab log and EventLog. Ship the Needs/Clock and Save tabs working now.
```

**Test:** the lab opens only in debug builds, every tab is reachable by keyboard and controller, and a sample scenario prints PASS and FAIL correctly.

**Lab checklist:** Needs/Clock and Save tabs work; scenario runner runs; placeholder tabs listed for later steps.

---

## Prompt 21A: Camera occlusion handling

```
Step 21A: Implement occlusion handling for the fixed orthographic camera, from design brief world layout section 3.7:
- Occlusion test for the camera: for each tracked target (player, current interaction/dialogue/quest target, and up to a tunable N nearest NPCs), cast 2-3 rays (feet, torso, head) along the camera's -forward direction toward the camera against a dedicated "occluder" collision layer; verify the physics layer setup with verify-api
- Building fade: buildings in group occluder_building use one shared building shader/material with a fade parameter (dithered discard, no alpha sorting, works in Compatibility; verify per-instance uniform support in Compatibility with verify-api, otherwise use per-building material instances); reference-count tracked targets per building so it only un-fades when none are behind it; smooth fade speed and a minimum hold time to prevent flicker
- Silhouette: occluded characters show a flat tinted silhouette through the occluder (faction color from the art bible), only while occluded; verify the depth-test-disabled approach in Compatibility
- Tuning resource (fade_alpha, fade_speed, hold_time, max_tracked_npcs, ray heights, target height), and an F1 debug toggle that draws rays and lists faded buildings
- Expose a request_cutaway(building_id) API for future interior cutaway reuse
- Establish the convention for all future buildings: group occluder_building, shared material, collider matching the visible mesh
```

**Test:** walking the player or an NPC behind a building fades that building (and only that building), the character shows a tinted silhouette through it, the building stays faded while any tracked target is behind it and un-fades only when none are, and the F1 toggle shows the rays and faded-building list.

**Lab checklist:** F1 occlusion debug toggle shows rays and faded buildings (done in Step 21A).

---

## Prompt 21: Stats, skills and perks

```
Step 21: Implement the stats, skills and perks systems from design brief section 6A and data templates section 18 (18.1 to 18.5, 18.8 and the stats/skills part of 18.9):
- Six stats (sipag, diskarte, pakikisama, talino, tapang, tibay) with character creation: baseline, +2 from the starting trait, 4 free points
- Growth Points earned from skill milestones, promotions and major quests, and a "Sarili" (Self) tab in the Kuwaderno to spend them
- 17 skills defined in data, with XP, levels, diminishing returns per day, mentor requirement above level 6, and unlocks per level
- Perk selection at milestones with exclusive choices
- Make stat_gte, skill_gte, has_perk, has_title and check live in the ConditionEvaluator and the validators, and make add_skill_xp, add_stat, add_growth_points, add_perk and add_title live in the EffectRunner
- Skill checks with the seeded formula, a Risky/Even/Likely/Safe label, retry rules and mandatory fail-forward blocks
- Show stat/skill tags on dialogue choices, for example [Diskarte 5]
- Bump the save to version 2 with a migration, and add stats, skills, perks, titles, growth_points and check_log to the save per data templates section 18.9
- Replace the validator's route_type approximation with the real rule: every quest web goal needs 2+ routes using different skills or stats, plus one route with no requirement
- Retrofit existing quests (the "Get a barangay clearance" web and the bullying_court side quest) with skill/stat check variants that have fail_forward

Create two working examples: one skill used outside quests with a perk choice, and one dialogue choice with a bureaucracy check that fails forward. (Cooking recipes come with Prompt 27, haggling with Prompt 22.)
```

**Test:** creating a character applies the starting bonus, using a skill raises XP with diminishing returns, a level-up grants a perk choice and a Growth Point, a failed check leads to a different (not dead-end) result, and a version 1 save migrates to version 2 and survives a reload.

**Lab checklist:** add a Stats/Skills tab: set stats and skills, add XP with a breakdown, preview a check's score and chance; add a "save v1 -> v2 migration" scenario.

---

## Prompt 22: Economy and inventory

```
Step 22: Implement economy and inventory from mechanics addendum section A and data templates section 20: pesos on GameState, an inventory with item stacks, shops defined in /data/shops/, buying and selling, haggling as a seeded skill check (diskarte/haggling) with fail_forward, rent on a fixed schedule that creates a Kuwaderno debt when unpaid, an Inventory tab in the Kuwaderno, and make add_pesos, add_item, remove_item and the matching conditions live. Bump the save version with a migration for pesos, inventory and shop state. Values marked OPEN in addendum section G stay as tunable placeholders listed in open-questions.md.
```

**Test:** you can buy and sell at the sari-sari store, haggling changes the price deterministically for a given seed, unpaid rent appears as a debt once (not duplicated on reload), and the save migrates and reloads with pesos and inventory intact.

**Lab checklist:** fill the Economy tab; add scenarios "buy/haggle/reload determinism" and "rent debt on day 1, paid, not duplicated on reload".

---

## Prompt 23: Relationships and social actions

```
Step 23: Implement relationships and social actions from mechanics addendum section B and data templates section 21: a per-NPC relationship value with tiers, social actions (chat, gift, ask_rumor, offer_help and the rest listed there) with daily diminishing returns and a day reset, gift likes/dislikes from NPC data, idle decay, Social need refill, NPC memory tags from notable actions, and save fields for relationship state. Social actions appear in the interaction action list and are focus-navigable.
```

**Test:** repeating an action the same day gives less each time and resets the next day, liked/disliked/neutral gifts change the relationship differently, a relationship decays after idle days, and everything survives a reload.

**Lab checklist:** fill the People tab; add scenarios "social diminishing returns and day reset" and "gift liked/disliked/neutral".

---

## Prompt 24: Jobs and careers

```
Step 24: Implement jobs and career progression from design brief section 6A.4 and data templates sections 18.6, 18.7 and 18.9 (requires pesos from Prompt 22):
- Job tracks with ranks defined in /data/jobs/, a main job slot and a gig slot
- Shifts as time blocks (the player walks to the workplace, skipping or being late has penalties), pay in pesos on shift completion and a work-action loop with simple mini-actions
- Performance meter per shift calculated from stats, skills, needs state, punctuality and work-event choices
- Random work events with skill checks and consequences, and at least one conflict-of-interest event
- Promotion rules (average performance over recent shifts, minimum skills, boss relationship, and an open vacancy via the vacancy system), quitting and firing with NPC memory tags
- Economy links: economic_health can cut hours or close jobs
- Mentors (NPC skills and teaches fields) with lessons at scheduled times
- A Jobs tab in the Kuwaderno, job conditions live, and job state in the save with a migration
- Add a placeholder location for Lucero's Carinderia and wire Dante as a cooking mentor there

Build the food_service track at Lucero's Carinderia (dishwasher to cook) and one gig (a delivery errand). Show a clear performance breakdown after each shift.
```

**Test:** you can get hired, work shifts, see performance change with your needs and choices, get promoted when a vacancy opens, get fired for repeated lateness, and learn cooking from Dante.

**Lab checklist:** add a Jobs tab: hire/fire, run a shift with chosen inputs and show the performance breakdown, force a vacancy.

---

## Prompt 25: Chunk streaming prototype

```
Step 25: Build a chunk streaming prototype per design brief world layout sections 3.1-3.5 and build order steps 1-2, then move the Tabing-Ilog district onto it. Keep LocationService anchors, NpcDirector, day/night lighting, city state visual variants, occlusion and navigation all working under streaming, and keep every existing test green. Add a seamless cutaway interior for player_room per world layout interiors rules, reusing request_cutaway from Step 21A. Do this work on a git branch.
```

**Test:** walking across the district loads and unloads chunks with no loading screens, anchors resolve correctly, NPCs keep their schedules, entering player_room cuts away seamlessly, and `bash tools/check_all.sh` still passes.

**Lab checklist:** add a Streaming debug view: loaded chunks, load radius, LOD per chunk, and a cutaway toggle.

---

## Prompt 26: Build mode and furniture

```
Step 26: Implement build mode and furniture from mechanics addendum section C and data templates section 22, inside player_room: furniture defined in /data/furniture/, rooms in /data/rooms/, place/rotate/move/sell with grid snapping and controller support, validity rules (bounds, overlap, door clearance, path check), sell refund and undo, comfort that scales sleep quality, and furniture state in the save. Values marked OPEN in addendum section G stay as tunable placeholders.
```

**Test:** you can buy, place, move and sell furniture with keyboard or controller, invalid placements are refused with a reason, selling refunds the set fraction and can be undone, sleep quality follows comfort, and the room survives a reload.

**Lab checklist:** fill the Build tab; add scenarios "furniture invalid placements", "sell refund 50 percent and undo" and "comfort-scaled sleep".

---

## Prompt 27: Mini-activities framework

```
Step 27: Implement the mini-activity framework from mechanics addendum section D and data templates section 23: activities defined in /data/activities/, start requirements, a shared activity scene interface, results that feed skill XP, needs, items and pesos through the EffectRunner, and an end-of-activity summary. Build cooking (recipes using inventory items, cooking skill XP, a perk choice) plus one more activity that I will choose when the step is planned.
```

**Test:** each activity can be started from the world, rewards match the data, cooking consumes ingredients and raises cooking XP, and the summary shows what changed.

**Lab checklist:** fill the Activities tab: list activities, start one ignoring requirements, show the last summary.

---

## Prompt 28: Collectibles, cultural references and photo mode

```
Step 28: Implement the collectibles framework from world layout section 6 (template 6.1, /data/collectibles/sets.json) and mechanics addendum section E, the cultural reference system from design brief section 10A and data templates section 17 (cultural_ref definitions, Pinoy Notes unlocked in a Pinoy Notes tab in the Kuwaderno, sets with rewards, a discovery tracker saved with the game, the validator and a per-district coverage debug tool), and a photo mode per world layout section 7. Implement three culture examples end to end: the slipper-of-authority visual gag on Lola Pacing, the Mano Po interaction with elders, and the politician-name-on-everything placements scaling with corruption_level.
```

**Test:** you notice each reference in the world, a Pinoy Note appears in the Pinoy Notes tab, collecting a full set grants its reward, photo mode can be entered and exited with keyboard or controller, and the coverage tool lists references per district.

**Lab checklist:** add a Collectibles tab: grant/clear collectibles and Pinoy Notes, show set progress, run the coverage tool.

---

## After the Vertical Slice

Use this list as your roadmap. Give the AI one at a time using the same style as above:

1. Replace placeholder art with licensed or commissioned 2.5D assets and a cel-shader pass
2. Add districts 2 and 3 (Palengke Row, Daungan) with unlock routes
3. Act 2 webs and the Tita Nena discovery
4. Evidence choice system and faction consequences
5. Media systems: Radyo Ilog, vlogger, student paper
6. Election system and campaign mechanics
7. Typhoon sequence and evacuation gameplay
8. Endgame sandbox and legacy screen
9. Voice, audio and music
10. Steam integration (achievements, cloud saves) and store page

---

## Useful Recovery Prompts

**When the AI breaks something:**
```
Stop adding features. Here is the error/behavior: [paste]. Find the root cause, explain it in two sentences, then make the smallest fix. Do not refactor unrelated code.
```

**When code is getting messy:**
```
Before the next feature, review the project for duplicated logic, hardcoded content and missing validation against my data templates. List the top 5 issues by importance and fix them one at a time, asking me before each.
```

**When you start a new chat:**
```
Here are my design brief and data templates, and the current folder tree and CHANGELOG. We are at Step [N]. Summarize the current state in 5 lines and wait for my next instruction.
```

**When you want to add something new:**
```
I want to add [feature]. First, check whether it conflicts with the design brief or data templates and tell me what data files, scripts and tests it needs. Wait for my approval before coding.
```

**Before publishing:**
```
Audit the project for: any assets without a logged license in ASSETS.md, any text or names that resemble real people, brands or other games, any hardcoded content, and any AI-generated content I need to disclose on Steam. Report only; do not change anything.
```
