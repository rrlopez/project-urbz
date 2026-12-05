# UGNAYAN: Data Templates and Schemas

> Companion to `UGNAYAN_design_brief.md`. Give this to the coding AI after the brief. All game content lives in JSON files that follow these shapes. **Code must read these files; never hardcode NPCs, quests, dialogue or items.** If a field is needed that is not here, add it to the schema and update this file first.

## 0. Conventions

- **IDs:** `snake_case`, unique per file type, never reused. Reference other content only by ID.
- **Time:** 24h strings `"HH:MM"`. Day types: `weekday`, `weekend`, `payday`, `fiesta`, `typhoon_warning`, `typhoon_landfall`, `election_week`, `brownout`.
- **Scales:** traits and faction standing use `0.0-1.0` (traits) or `-100..100` (faction standing). Trust and Influence are integers `0..100` each.
- **Text:** all player-facing strings use localization keys, e.g. `"text_key": "lola_pacing.greeting.01"`, with strings stored in `/data/text/en.json`. (Inline text is fine in early prototypes, but keep it easy to migrate.)
- **Validation:** write a small validator script that loads every file, checks required fields, and checks that every referenced ID exists. Run it on startup in debug builds.

### Folder layout

```
/data
  npcs/            one file per NPC
  schedules/       shared schedule templates
  quests/          nodes, side quests, quest webs
  dialogue/        scripts per NPC or scene
  items/
  events/          scheduled and conditional world events
  culture/         cultural references, Pinoy Notes and sets (section 17)
  stats/           stats and growth rules (section 18)
  skills/          skills, unlocks and perks (section 18)
  jobs/            career tracks, gigs and rules (section 18)
  titles/          titles (section 18)
  locations/       location ids, tags and navigation anchors
  city_state.json  starting values of city variables
  factions.json
  rules/           trigger-and-effect rules (global)
  text/en.json     localization strings
```

---

## 1. Condition Language

Used everywhere (quests, schedule overrides, dialogue options, events, rules). A condition is an object. Combine with `all`, `any`, `not`.

```json
{
  "all": [
    { "flag": "met_kapitan_gar" },
    { "not": { "flag": "gar_exposed" } },
    { "trust_gte": 10 },
    { "any": [
      { "influence_gte": 20 },
      { "faction": { "id": "residents", "gte": 30 } }
    ]}
  ]
}
```

### Supported condition keys

| Key | Meaning |
|---|---|
| `flag` / `not_flag` | A named boolean world flag is set / unset |
| `trust_gte`, `trust_lte` | Player Community Trust threshold |
| `influence_gte`, `influence_lte` | Player Influence threshold |
| `faction` | `{ "id": "...", "gte": n }` or `"lte": n` |
| `city` | `{ "var": "flood_readiness", "gte": 40 }` (or `lte`) |
| `npc_trait` | `{ "npc": "dante_lucero", "trait": "bold", "gte": 0.6 }` |
| `npc_state` | `{ "npc": "kapitan_gar", "is": "active" }` (active, hidden, relocated, gone) |
| `npc_relationship` | `{ "npc": "sol_camacho", "gte": 20 }` |
| `has_item` | Item id in inventory |
| `debt` | `{ "direction": "owed_to_player", "npc": "lola_pacing", "gte": 1 }` or `"owed_by_player"` |
| `quest` | `{ "id": "bullying_court", "state": "done" }` (locked, available, active, done, failed) |
| `clue` | Clue id collected |
| `day_type` | Current day type |
| `time_between` | `["18:00", "23:00"]` |
| `season` | `dry`, `fiesta`, `rainy`, `election` |
| `chance` | `0.25` random roll per evaluation (use sparingly; seed it so saves stay consistent) |
| `stat_gte`, `skill_gte`, `has_perk`, `job`, `job_performance_gte`, `has_title`, `check` | Stats, skills, perks, jobs and checks; see section 18.4 |

---

## 2. Effect Language

An effect is an object. Effects are arrays executed in order.

```json
[
  { "set_flag": "store_saved_from_demolition" },
  { "add_trust": 5 },
  { "add_influence": -2 },
  { "faction_delta": { "id": "residents", "amount": 10 } },
  { "city_delta": { "var": "community_cohesion", "amount": 3 } },
  { "trait_delta": { "npc": "dante_lucero", "trait": "bold", "amount": 0.2 } },
  { "relationship_delta": { "npc": "lola_pacing", "amount": 10 } },
  { "add_debt": { "direction": "owed_to_player", "npc": "dante_lucero", "size": "small", "note_key": "debt.dante.free_meals" } },
  { "add_clue": "name_on_list" },
  { "start_quest": "bullying_court" },
  { "set_quest_state": { "id": "bullying_court", "state": "done" } },
  { "set_npc_state": { "npc": "kapitan_gar", "state": "hidden", "until_flag": "gar_scandal_over" } },
  { "move_npc_home": { "npc": "lola_pacing", "location": "resettlement_site_north" } },
  { "spawn_npc": "new_vendor_a" },
  { "add_schedule_override": { "npc": "lola_pacing", "override_id": "late_night_open" } },
  { "give_item": { "id": "stamped_clearance", "qty": 1 } },
  { "start_rumor": "rumor_gar_took_money" },
  { "play_event": "barangay_meeting" },
  { "unlock_district": "palengke_row" },
  { "unlock_service": "jeepney_fast_travel" },
  { "add_skill_xp": { "skill": "cooking", "amount": 12 } },
  { "add_stat": { "stat": "tapang", "amount": 1 } }
]
```

More effects for stats, skills, perks and jobs are listed in section 18.4.

Debt sizes: `small`, `medium`, `large`. Each size maps to a value in `/data/rules/debt_sizes.json`.

---

## 3. NPC File (`/data/npcs/<id>.json`)

```json
{
  "id": "lola_pacing",
  "display_name": "Lola Pacing",
  "full_name": "Pacita Dimagiba",
  "age": 74,
  "role_tags": ["landlady", "store_owner", "gossip_hub", "mentor_favors"],
  "faction": "residents",
  "tier": "main",
  "home_location": "sari_sari_store",
  "model": "chars/lola_pacing",
  "voice_style": "gruff_warm_sarcastic",

  "starting_state": "active",
  "wants": ["keep_family_home", "see_debts_repaid"],
  "secrets": [
    { "id": "pacing_borrowed_from_matibag", "reveal_condition": { "trust_gte": 40 }, "clue": "pacing_loan" }
  ],

  "traits": { "trusting": 0.6, "bitter": 0.2, "hopeful": 0.5, "afraid": 0.3, "loyal": 0.9 },
  "trait_limits": { "min": 0.0, "max": 1.0 },

  "schedule_template": "shopkeeper_default",
  "schedules": {
    "weekday": [
      { "from": "05:30", "to": "08:00", "location": "sari_sari_store", "activity": "open_store", "mood": "grumpy" },
      { "from": "08:00", "to": "09:00", "location": "poso", "activity": "gossip", "mood": "chatty" },
      { "from": "09:00", "to": "18:00", "location": "sari_sari_store", "activity": "tend_store", "mood": "neutral" },
      { "from": "18:00", "to": "21:00", "location": "home_upstairs", "activity": "watch_teleserye", "mood": "relaxed" },
      { "from": "21:00", "to": "05:30", "location": "home_upstairs", "activity": "sleep", "mood": "asleep" }
    ],
    "fiesta": [
      { "from": "06:00", "to": "23:00", "location": "plaza_kapitolyo", "activity": "sell_snacks", "mood": "festive" }
    ]
  },

  "schedule_overrides": [
    {
      "id": "late_night_open",
      "when": { "flag": "store_saved_from_demolition" },
      "priority": 10,
      "add_blocks": [
        { "day_type": "weekday", "from": "18:00", "to": "23:00", "location": "sari_sari_store", "activity": "late_night_open", "mood": "proud" }
      ]
    },
    {
      "id": "avoid_store_after_flood",
      "when": { "city": { "var": "flood_readiness", "lte": 20 }, "day_type": "typhoon_warning" },
      "priority": 20,
      "replace_day_type": "typhoon_warning",
      "blocks": [
        { "from": "00:00", "to": "24:00", "location": "chapel_shelter", "activity": "help_evacuees", "mood": "determined" }
      ]
    }
  ],

  "memory_tags": ["helped_store", "ignored_debt", "lied_to_her", "defended_in_public"],
  "dialogue_file": "dialogue/lola_pacing.json",
  "barks_file": "dialogue/barks/lola_pacing.json",

  "life_events": [
    {
      "id": "lola_hospitalized_after_flood",
      "when": { "all": [ { "day_type": "typhoon_landfall" }, { "city": { "var": "flood_readiness", "lte": 25 } } ] },
      "effects": [ { "set_npc_state": { "npc": "lola_pacing", "state": "hidden", "until_flag": "lola_recovered" } } ],
      "return_effects": [ { "trait_delta": { "npc": "lola_pacing", "trait": "afraid", "amount": 0.2 } } ]
    }
  ],

  "vacancy_role": "store_owner_tabing_ilog",
  "replacement_pool": ["store_owner_candidate_a", "store_owner_candidate_b"]
}
```

**Tiers:** `main` (story-critical, full dialogue), `supporting` (side quests, routines), `ambient` (barks only), `discoverable` (QoL, hidden). Only `main` and `supporting` need full trait and memory simulation; `ambient` can be cheap.

### 3.1 Discoverable NPC (QoL) example

```json
{
  "id": "jeepney_barker_manong_ben",
  "display_name": "Manong Ben",
  "tier": "discoverable",
  "faction": "civil_society",
  "starting_state": "hidden",
  "discovery": {
    "hints": ["rumor_barker_knows_all_routes", "jeepney_terminal_sign_odd"],
    "appear_when": { "all": [ { "day_type": "weekday" }, { "time_between": ["15:00", "17:00"] }, { "flag": "heard_barker_rumor" } ] },
    "locations": ["tricycle_terminal", "jeepney_loop_poblacion"],
    "reveal_effect": [ { "set_npc_state": { "npc": "jeepney_barker_manong_ben", "state": "active" } } ]
  },
  "unlock_on_favor": {
    "quest": "barker_lost_coin_purse",
    "reward": [ { "unlock_service": "jeepney_fast_travel" } ]
  },
  "services": [
    { "id": "jeepney_fast_travel", "cost": { "pesos": 8 }, "stops": ["tabing_ilog", "palengke_row", "poblacion"] }
  ]
}
```

---

## 4. Traits, Relationships and Memory

**Trait definitions** (`/data/rules/traits.json`):

```json
{
  "traits": [
    { "id": "trusting", "low_label": "suspicious", "high_label": "trusting" },
    { "id": "bitter", "low_label": "at_peace", "high_label": "bitter" },
    { "id": "hopeful", "low_label": "hopeless", "high_label": "hopeful" },
    { "id": "afraid", "low_label": "fearless", "high_label": "afraid" },
    { "id": "loyal", "low_label": "opportunist", "high_label": "loyal" },
    { "id": "bold", "low_label": "meek", "high_label": "bold" }
  ],
  "effects": [
    { "trait": "afraid", "gte": 0.7, "modifiers": ["dialogue_nervous_variant", "avoid_public_blocks", "refuse_risky_favors"] },
    { "trait": "bold", "gte": 0.7, "modifiers": ["join_protests", "confront_antagonists"] },
    { "trait": "bitter", "gte": 0.7, "modifiers": ["sarcastic_variant", "refuse_gifts"] }
  ]
}
```

**Memory** is stored in save data as tags with timestamps and weights:

```json
{
  "npc": "lola_pacing",
  "memories": [
    { "tag": "helped_store", "day": 12, "weight": 3, "public": true },
    { "tag": "ignored_debt", "day": 20, "weight": 1, "public": false }
  ]
}
```

Rules: memories decay slowly (`weight -= decay_per_week`), public memories spread to neighbors through the rumor system, and dialogue conditions can check memory tags (`{ "memory": { "npc": "lola_pacing", "tag": "helped_store" } }`).

---

## 5. Quest Node and Web (`/data/quests/`)

The main story is a **graph**. Each node is a scene or task, and each web has hubs and multiple entrances. Use the **equal-weight rule**: every route into a goal delivers one `clue`, one `suspense` beat and one `comedy` beat.

```json
{
  "id": "web_act1_clearance",
  "type": "web",
  "title_key": "web.act1.clearance.title",
  "hub_in": "hub_first_week_end",
  "hub_out": "hub_barangay_meeting",
  "nodes": [
    "clearance_shortcut_matibag",
    "clearance_longcut_clinic",
    "clearance_sidedoor_stamps",
    "clearance_gar_favor"
  ],
  "goal": "barangay_clearance",
  "min_nodes_to_clear": 1
}
```

```json
{
  "id": "clearance_shortcut_matibag",
  "type": "quest_node",
  "route_type": "shortcut",
  "district": "tabing_ilog",
  "title_key": "node.clearance.shortcut.title",
  "requires": { "all": [ { "flag": "met_kapitan_gar" }, { "influence_gte": 1 } ] },
  "objectives": [
    { "id": "visit_office", "type": "go_to", "location": "matibag_office_branch" },
    { "id": "accept_stamp", "type": "choice", "options": ["accept_stamp", "walk_away"] }
  ],
  "delivers": {
    "clue": "name_on_list",
    "suspense": "followed_after_visit",
    "comedy": "stamp_pad_runs_dry"
  },
  "on_complete": [
    { "give_item": { "id": "stamped_clearance", "qty": 1 } },
    { "add_influence": 2 },
    { "add_debt": { "direction": "owed_by_player", "npc": "rex_matibag", "size": "medium", "note_key": "debt.matibag.stamp" } },
    { "add_clue": "name_on_list" },
    { "set_flag": "being_followed" }
  ],
  "timers": [],
  "unlocks": ["node_followup_list"]
}
```

**Route types:** `shortcut` (fast, risky, leaves a debt or secret; more suspense, fewer clues), `longcut` (slow, relationships and clues; less tension), `sidedoor` (odd route, usually comic, reveals a clue). Quest webs must be validated so that every goal is reachable through at least two route types.

**Objective types:** `go_to`, `talk_to`, `have_item`, `choice`, `wait_until`, `use_object`, `collect_clue`, `survive_event`, `persuade` (skill or reputation check).

**Timers (ticking clocks):**

```json
{ "id": "demolition_notice", "days": 14, "on_expire": [ { "city_delta": { "var": "housing_security", "amount": -15 } }, { "play_event": "demolition_day_tabing_ilog" } ] }
```

---

## 6. Side Quest Example: Bullying at the Court (`/data/quests/bullying_court.json`)

Rule: 2-3 solutions, one clue or reveal, one joke, and consequences for NPC traits, routines and reputation. Keep tone humane; the bully has a story.

```json
{
  "id": "bullying_court",
  "type": "side_quest",
  "district": "tabing_ilog",
  "title_key": "sq.bullying_court.title",
  "giver": "jun_jun_pacheco",
  "available_when": { "all": [ { "quest": { "id": "arrival_first_week", "state": "done" } }, { "relationship_delta_gte": 0 } ] },
  "location": "basketball_court",
  "actors": ["jun_jun_pacheco", "tonyo_bully", "teacher_maam_rosario"],

  "setup_key": "sq.bullying_court.setup",
  "reveal": {
    "id": "tonyo_backstory",
    "clue_text_key": "sq.bullying_court.reveal",
    "how": ["talk_to_tonyo_alone", "ask_lola_pacing", "notice_empty_lunchbox"]
  },

  "solutions": [
    {
      "id": "talk_it_out",
      "label_key": "sq.bullying_court.opt.talk",
      "requires": { "any": [ { "trust_gte": 10 }, { "flag": "trait_friendly" } ] },
      "steps": ["find_tonyo", "listen_to_backstory", "offer_help_or_deal"],
      "effects": [
        { "trait_delta": { "npc": "tonyo_bully", "trait": "bitter", "amount": -0.2 } },
        { "relationship_delta": { "npc": "tonyo_bully", "amount": 15 } },
        { "add_trust": 3 },
        { "set_flag": "court_peaceful" }
      ]
    },
    {
      "id": "involve_teacher",
      "label_key": "sq.bullying_court.opt.teacher",
      "steps": ["find_teacher", "persuade_teacher", "teacher_intervenes"],
      "effects": [
        { "add_influence": 1 },
        { "set_flag": "teacher_watching_court" },
        { "add_schedule_override": { "npc": "teacher_maam_rosario", "override_id": "court_patrol" } }
      ]
    },
    {
      "id": "organize_older_kids",
      "label_key": "sq.bullying_court.opt.organize",
      "requires": { "faction": { "id": "residents", "gte": 10 } },
      "steps": ["recruit_two_older_kids", "run_pickup_game_truce"],
      "effects": [
        { "add_trust": 4 },
        { "city_delta": { "var": "community_cohesion", "amount": 2 } },
        { "add_schedule_override": { "npc": "tonyo_bully", "override_id": "plays_at_court" } }
      ]
    },
    {
      "id": "pick_a_side_badly",
      "label_key": "sq.bullying_court.opt.escalate",
      "hidden_until": "player_tries_threatening_tonyo",
      "effects": [
        { "trait_delta": { "npc": "tonyo_bully", "trait": "bitter", "amount": 0.3 } },
        { "set_flag": "court_tension_high" },
        { "start_rumor": "rumor_gang_forming_at_court" }
      ]
    }
  ],

  "comedy_beat_key": "sq.bullying_court.joke",
  "fail_state": { "when": { "flag": "court_tension_high" }, "followup_quest": "court_gang_rumor" },

  "ripple": [
    { "when": { "flag": "court_peaceful" }, "effects": [ { "add_schedule_override": { "npc": "jun_jun_pacheco", "override_id": "plays_after_school" } } ] }
  ]
}
```

---

## 7. Dialogue (`/data/dialogue/<id>.json`)

Node-based, with conditions on choices and effects on lines. Keep lines short and funny; use barks for ambient chatter.

```json
{
  "id": "lola_pacing_intro",
  "speaker": "lola_pacing",
  "start": "greeting",
  "nodes": {
    "greeting": {
      "variants": [
        { "when": { "not_flag": "met_lola" }, "text_key": "lola.intro.first", "next": "debt_talk" },
        { "when": { "memory": { "npc": "lola_pacing", "tag": "helped_store" } }, "text_key": "lola.greet.grateful", "next": "menu" },
        { "when": {}, "text_key": "lola.greet.default", "next": "menu" }
      ]
    },
    "debt_talk": {
      "text_key": "lola.debt.talk",
      "choices": [
        { "text_key": "pc.offer_help", "effects": [ { "add_trust": 1 }, { "relationship_delta": { "npc": "lola_pacing", "amount": 5 } } ], "next": "menu" },
        { "text_key": "pc.dodge", "effects": [ { "relationship_delta": { "npc": "lola_pacing", "amount": -3 } } ], "next": "menu" },
        { "text_key": "pc.ask_about_tita", "requires": { "not_flag": "asked_about_tita" }, "effects": [ { "set_flag": "asked_about_tita" }, { "add_clue": "tita_three_weeks_gone" } ], "next": "tita_info" },
        { "text_key": "pc.accept_stamp", "choice_id": "accept_stamp", "next": "menu" }
      ]
    },
    "menu": { "text_key": "lola.menu", "choices": [ { "text_key": "pc.ask_work", "next": "work" }, { "text_key": "pc.leave", "end": true } ] }
  }
}
```

A choice may carry an optional `choice_id` field (Step 13 Decision 2): when the
player picks it, `DialogueRunner.choose()` emits `EventBus.quest_choice_made(choice_id)`
in addition to running its `effects`, so a quest node's `choice` objective
(section 5) can react to it without a direct dependency on dialogue content.

A node or variant may carry an optional `speaker` field (Step 21 readability
pass) overriding the dialogue's top-level `speaker` for that line only (e.g. a
narration line inside an otherwise NPC-voiced dialogue). The special value
`"narrator"` shows the localized "Narrator" label instead of an NPC's
`display_name`; any other value must resolve against `/data/npcs`. Falls back
to the dialogue-level `speaker` when omitted.

**Localization sample (`/data/text/en.json`):**

```json
{
  "lola.intro.first": "Your aunt owes me 4,200 pesos. You owe me a hello. Which one are we starting with?",
  "lola.greet.default": "Oh, it's you. Did you eat? No? Good, that means you'll buy something.",
  "pc.offer_help": "I can help around the store.",
  "pc.dodge": "Hello! Wow, great weather."
}
```

**Barks (`/data/dialogue/barks/<npc>.json`):** short lines triggered by context.

```json
{
  "npc": "lola_pacing",
  "barks": [
    { "when": { "day_type": "typhoon_warning" }, "lines": ["bark.lola.typhoon.01", "bark.lola.typhoon.02"], "cooldown_min": 30 },
    { "when": { "time_between": ["05:30", "08:00"] }, "lines": ["bark.lola.morning.01"], "cooldown_min": 60 }
  ]
}
```

---

## 8. Kuwaderno Entries (player save data and content definitions)

Content definitions (`/data/kuwaderno/clues.json`):

```json
{
  "clues": [
    {
      "id": "name_on_list",
      "title_key": "clue.name_on_list.title",
      "type": "document",
      "page": "list_page_1",
      "links_to": ["matibag_network", "orange_marks"],
      "reliability": 0.9,
      "can_be_forged": true
    },
    {
      "id": "stamp_clerk_rumor",
      "title_key": "clue.stamp_clerk_rumor.title",
      "type": "rumor",
      "links_to": ["ghost_contractors"],
      "reliability": 0.5
    }
  ],
  "mysteries": [
    {
      "id": "embankment_fraud",
      "required_clue_types": 2,
      "clue_pool": ["name_on_list", "stamp_clerk_rumor", "substandard_materials_memo", "tita_final_pages"],
      "solve_threshold": 3
    }
  ]
}
```

Clue types: `document`, `person` (testimony), `object`, `rumor`. A mystery is solvable through multiple clue types so players can reach it however they explore.

Player save for the Kuwaderno:

```json
{
  "debts": [
    { "id": "d_001", "direction": "owed_by_player", "npc": "lola_pacing", "size": "small", "note_key": "debt.lola.first_week", "created_day": 1, "due_day": null }
  ],
  "promises": [
    { "id": "p_001", "npc": "sol_camacho", "text_key": "promise.sol.clinic_saturday", "due_day": 9, "state": "open" }
  ],
  "collected_clues": ["tita_three_weeks_gone", "name_on_list"],
  "pinned_connections": [ { "from": "name_on_list", "to": "matibag_network" } ]
}
```

---

## 9. Locations (`/data/locations/<district>.json`)

```json
{
  "district": "tabing_ilog",
  "unlock": { "start_unlocked": true },
  "locations": [
    { "id": "sari_sari_store", "name_key": "loc.sari_sari_store", "scene": "scenes/districts/tabing_ilog/store.tscn", "tags": ["shop", "social_hub"], "anchors": ["counter", "door", "bench"] },
    { "id": "poso", "name_key": "loc.poso", "tags": ["water", "gossip"], "anchors": ["queue_start", "pump"] },
    { "id": "basketball_court", "name_key": "loc.court", "tags": ["event_space", "kids"], "anchors": ["center", "bleachers"] }
  ]
}
```

District unlock paths (`/data/locations/unlocks.json`):

```json
{
  "palengke_row": {
    "routes": [
      { "id": "trust_route", "when": { "quest": { "id": "vendors_shakedown", "state": "done" } } },
      { "id": "influence_route", "when": { "influence_gte": 15 } }
    ]
  }
}
```

---

## 10. Items (`/data/items/<id>.json`)

```json
{
  "id": "stamped_clearance",
  "name_key": "item.stamped_clearance",
  "type": "document",
  "stackable": false,
  "value_pesos": 0,
  "tags": ["official", "quest"],
  "can_be_forged": false,
  "effects_on_use": []
}
```

```json
{
  "id": "pandesal_bag",
  "name_key": "item.pandesal_bag",
  "type": "food",
  "stackable": true,
  "value_pesos": 20,
  "effects_on_use": [ { "need_delta": { "need": "hunger", "amount": 25 } }, { "need_delta": { "need": "peace", "amount": 2 } } ]
}
```

---

## 11. Needs (`/data/rules/needs.json`)

```json
{
  "needs": [
    { "id": "hunger", "start": 70, "decay_per_hour": 4, "critical": 15 },
    { "id": "energy", "start": 80, "decay_per_hour": 3, "critical": 10 },
    { "id": "hygiene", "start": 75, "decay_per_hour": 2, "critical": 15 },
    { "id": "fun", "start": 60, "decay_per_hour": 2, "critical": 10 },
    { "id": "social", "start": 60, "decay_per_hour": 2, "critical": 10 },
    { "id": "peace", "start": 70, "decay_per_hour": 1, "critical": 20, "drivers": ["open_debts", "active_timers", "being_followed"] }
  ]
}
```

**Interactable object (`/data/objects/<id>.json`):**

```json
{
  "id": "water_pump_poso",
  "name_key": "obj.poso",
  "actions": [
    { "id": "fetch_water", "label_key": "act.fetch_water", "duration_min": 10, "needs": [ { "need": "hygiene", "amount": 5 } ], "social_chance": 0.4 },
    { "id": "eavesdrop", "label_key": "act.eavesdrop", "duration_min": 15, "requires": { "time_between": ["06:00", "09:00"] }, "may_give": ["rumor"] }
  ]
}
```

`skill_xp` is an optional `{"skill_id": amount}` dict on any action. ActionRunner calls `GameState.add_skill_xp` for each entry on finish (diminishing returns, Talino bonus and milestones apply). Example: `"skill_xp": {"cooking": 6}`.

---

## 12. Reputation, Factions and City State

`/data/factions.json`:

```json
{
  "factions": [
    { "id": "residents", "name_key": "fac.residents", "start": 0 },
    { "id": "machine", "name_key": "fac.machine", "start": 0 },
    { "id": "business", "name_key": "fac.business", "start": 0 },
    { "id": "media", "name_key": "fac.media", "start": 0 },
    { "id": "civil_society", "name_key": "fac.civil_society", "start": 0 }
  ]
}
```

`/data/city_state.json` (starting values, 0-100):

```json
{
  "vars": {
    "housing_security": 55,
    "flood_readiness": 30,
    "corruption_level": 70,
    "community_cohesion": 50,
    "economic_health": 45,
    "information_climate": 40
  },
  "visual_thresholds": [
    { "var": "flood_readiness", "lte": 20, "world_state": "drains_clogged_visible" },
    { "var": "flood_readiness", "gte": 60, "world_state": "drains_cleared_new_pumps" },
    { "var": "community_cohesion", "gte": 70, "world_state": "murals_and_festival_lights" },
    { "var": "housing_security", "lte": 25, "world_state": "orange_marks_spreading" }
  ]
}
```

Each threshold swaps scene variants (props, signage, NPC crowd density, ambient audio).

---

## 13. Events and Global Rules

World events (`/data/events/<id>.json`):

```json
{
  "id": "barangay_meeting",
  "type": "scripted_event",
  "trigger": { "all": [ { "quest": { "id": "web_act1_clearance", "state": "done" } }, { "day_type": "weekday" } ] },
  "location": "basketball_court",
  "time": "19:00",
  "participants": ["kapitan_gar", "ka_dencio", "vergara_rep", "lola_pacing"],
  "player_options_depend_on": ["trust", "influence", "faction.residents", "clues_collected"],
  "outcomes": [
    { "id": "community_resists", "when": { "trust_gte": 20 }, "effects": [ { "set_flag": "act2_path_resistance" } ] },
    { "id": "deal_brokered", "when": { "influence_gte": 20 }, "effects": [ { "set_flag": "act2_path_deal" } ] },
    { "id": "chaos", "when": {}, "effects": [ { "set_flag": "act2_path_chaos" } ] }
  ]
}
```

Global trigger-and-effect rules (`/data/rules/world_rules.json`), evaluated daily:

```json
{
  "rules": [
    {
      "id": "flooded_block_empties",
      "when": { "city": { "var": "flood_readiness", "lte": 20 }, "season": "rainy" },
      "effects": [ { "city_delta": { "var": "housing_security", "amount": -2 } }, { "set_world_state": "poso_queue_short" } ],
      "cooldown_days": 7
    },
    {
      "id": "new_migrants_after_typhoon",
      "when": { "flag": "typhoon_landfall_done" },
      "effects": [ { "spawn_npc": "migrant_family_a" }, { "spawn_npc": "migrant_family_b" } ],
      "once": true
    }
  ]
}
```

**Vacancy system (`/data/rules/vacancies.json`):**

```json
{
  "roles": {
    "store_owner_tabing_ilog": {
      "when_vacant_for_days": 5,
      "fill_from": ["store_owner_candidate_a", "store_owner_candidate_b"],
      "select_by": { "city": { "var": "economic_health", "gte": 40 } }
    }
  }
}
```

---

## 14. Rumors (`/data/rumors/<id>.json`)

```json
{
  "id": "rumor_gar_took_money",
  "text_key": "rumor.gar_took_money",
  "truth": "partly_true",
  "start_locations": ["poso", "sari_sari_store"],
  "spread_rate": 0.3,
  "channels": { "gossip": 1.0, "radio": 2.0, "social_media": 3.0 },
  "effects_when_believed": [ { "faction_delta": { "id": "machine", "amount": -3 } }, { "trait_delta": { "npc": "kapitan_gar", "trait": "afraid", "amount": 0.1 } } ],
  "can_be_corrected_by": ["radio_correction_ate_weng", "show_document_receipt"]
}
```

---

## 15. Save Data Shape

```json
{
  "version": 1,
  "clock": { "day": 12, "time": "14:30", "season": "dry", "day_type": "weekday", "total_minutes": 16470, "forced_day_type": "" },
  "player": { "needs": {}, "inventory": {}, "trust": 12, "influence": 4, "position": { "x": 0, "y": 0, "z": 0 } },
  "factions": { "residents": 15, "machine": -5, "business": 0, "media": 3, "civil_society": 2 },
  "city": { "housing_security": 55, "flood_readiness": 30, "corruption_level": 70, "community_cohesion": 52, "economic_health": 45, "information_climate": 40 },
  "flags": ["met_lola", "met_kapitan_gar"],
  "quests": { "arrival_first_week": "done", "bullying_court": "active" },
  "quest_progress": { "bullying_court": { "objective_index": 1, "objective_started_day": 9 } },
  "npcs": {
    "lola_pacing": { "state": "active", "location": "poso", "traits": {}, "relationship": 12, "memories": [], "active_overrides": [] }
  },
  "npc_extra": {
    "lola_pacing": { "until_flag": "", "return_effects": [], "home_override": "" }
  },
  "spawned_npcs": [],
  "kuwaderno": { "debts": [], "promises": [], "collected_clues": [], "pinned_connections": [], "next_debt_number": 1 },
  "timers": [],
  "rumors": [],
  "rng": { "seed": 1, "roll_counter": 0 },
  "unlocked_services": [],
  "events_fired": [],
  "side_quest_ripples_fired": {},
  "world_rules_fired": {},
  "life_events_fired": {},
  "vacancy_days": {},
  "filled_vacancies": {},
  "tutorial": { "completed_steps": [] }
}
```

`tutorial.completed_steps` (added Step 20, section 19): Array of completed tutorial step ids, so a reload/Continue doesn't re-show a finished prompt.

`player.name`/`player.trait`/`player.pesos` and `player.needs`' `season` field are not written yet: no GameState field backs them (docs/wiki/open-questions.md). `npcs.<id>.location` is write-only (the NPC's live resolved block when the save was written); on load it is always recomputed by NpcDirector/ScheduleResolver, never restored from the file. `flags` is written as an array of the true-valued flag ids; on load it is rebuilt into a dict with each id set to `true`.

Always include a `version` and write migration code when the schema changes.

---

## 16. Implementation Notes for the AI

1. **Build the condition/effect evaluator first** (`ConditionEvaluator`, `EffectRunner`). Everything else depends on it. Write unit tests with a few sample conditions.
2. **Then the data loader and validator**, which reports missing IDs and malformed files clearly.
3. **Schedule resolution order:** pick the day type, apply the highest-priority override that matches, fall back to the NPC's base schedule, then fall back to the template.
4. **Level of detail:** fully simulate NPCs within a radius of the player or inside the current district; others use a cheap "expected location by time" lookup, and snap into place on arrival.
5. **Event bus:** emit signals like `day_changed`, `flag_set`, `npc_state_changed`, `quest_state_changed`, `city_var_changed`, so systems stay decoupled.
6. **Determinism:** seed all `chance` rolls from the save so reloading does not change outcomes.
7. **Content debugging tools:** an in-game debug panel to set flags, jump time, force day types, teleport, and spawn or hide NPCs. This will save the most time.
8. **First content to author for the slice:** Lola Pacing, Jun-Jun, Kapitan Gar, Sol, Ka Dencio, `web_act1_clearance` (3 nodes), `bullying_court`, `barangay_meeting`, and `jeepney_barker_manong_ben` as the discoverable example.

---

## 17. Cultural References and Pinoy Notes (`/data/culture/`)

Supports design brief section 10A. Each reference is a world element (ambient gag, mechanic, dialogue line or prop) tagged with a `cultural_ref` ID. Discovering it unlocks a short **Pinoy Note** in the Kuwaderno. Notes are collectibles with set rewards.

### 17.1 Reference definition (`/data/culture/refs/<id>.json`)

```json
{
  "id": "ref_slipper_of_authority",
  "category": "visual_gag",
  "district_tags": ["tabing_ilog"],
  "layer_one_key": "ref.slipper.layer1",
  "pinoy_note_id": "note_slipper_of_authority",
  "trigger": {
    "type": "npc_state_visual",
    "npc": "lola_pacing",
    "when": { "mood": "angry" }
  },
  "discover_on": ["seen", "interacted"],
  "cooldown_min": 30,
  "variants": ["slipper_raised", "slipper_thrown_comedic_miss"],
  "sensitivity_review": "approved"
}
```

**Categories:** `visual_gag`, `ambient_audio`, `sign_comedy`, `mechanic`, `dialogue_gag`, `event_set_piece`, `running_gag`.

**Discovery types (`discover_on`):** `seen` (visible on screen for a few seconds), `interacted` (player used it), `completed` (finished a mini-game or event), `overheard` (heard in dialogue or radio).

### 17.2 Pinoy Note (`/data/culture/notes/<id>.json`)

```json
{
  "id": "note_slipper_of_authority",
  "title_key": "note.slipper.title",
  "body_key": "note.slipper.body",
  "ref_id": "ref_slipper_of_authority",
  "set": "home_and_family",
  "rarity": "common",
  "unlock_effects": [ { "add_pinoy_note": "note_slipper_of_authority" } ]
}
```

Localization example (`/data/text/en.json`):

```json
{
  "note.slipper.title": "The slipper of authority",
  "note.slipper.body": "In many Filipino homes a raised slipper is the final warning. It is rarely thrown and always feared. Aim is legendary."
}
```

Notes should be **one or two short, funny sentences**, never a lecture.

### 17.3 Sets and rewards (`/data/culture/sets.json`)

```json
{
  "sets": [
    { "id": "home_and_family", "name_key": "set.home_and_family", "count": 8,
      "rewards": [ { "at": 4, "effects": [ { "unlock_service": "lola_extra_dialogue" } ] },
                   { "at": 8, "effects": [ { "set_flag": "pinoy_home_expert" }, { "add_trust": 3 } ] } ] },
    { "id": "street_and_transport", "name_key": "set.street_and_transport", "count": 8, "rewards": [] },
    { "id": "politics_and_power", "name_key": "set.politics_and_power", "count": 8, "rewards": [] },
    { "id": "food_and_market", "name_key": "set.food_and_market", "count": 8, "rewards": [] },
    { "id": "belief_and_festival", "name_key": "set.belief_and_festival", "count": 8, "rewards": [] }
  ]
}
```

### 17.4 Mechanic-type references (examples)

```json
{
  "id": "ref_bahala_na",
  "category": "mechanic",
  "action": "bahala_na_gamble",
  "uses_per_day": 1,
  "outcomes": [
    { "id": "lucky", "weight": 30, "effects": [ { "add_pesos": 50 } ], "text_key": "bahala.lucky" },
    { "id": "meh", "weight": 50, "effects": [], "text_key": "bahala.meh" },
    { "id": "oops", "weight": 20, "effects": [ { "need_delta": { "need": "peace", "amount": -5 } } ], "text_key": "bahala.oops" }
  ],
  "pinoy_note_id": "note_bahala_na",
  "seeded_random": true
}
```

```json
{
  "id": "ref_mano_po",
  "category": "mechanic",
  "action": "mano_po",
  "valid_targets": { "npc_tag": "elder" },
  "effects": [ { "relationship_delta": { "npc": "$target", "amount": 3 } }, { "add_memory": { "npc": "$target", "tag": "showed_respect" } } ],
  "pinoy_note_id": "note_mano_po"
}
```

```json
{
  "id": "ref_filipino_time",
  "category": "event_set_piece",
  "applies_to_event_tags": ["social_event"],
  "late_start_minutes": { "min": 10, "max": 90 },
  "on_player_early": { "dialogue": "ref.filipino_time.early", "effects": [ { "relationship_delta": { "npc": "host", "amount": 1 } } ] },
  "pinoy_note_id": "note_filipino_time"
}
```

### 17.5 Politician-name satire (placement data)

```json
{
  "id": "ref_name_on_everything",
  "category": "running_gag",
  "placements": [
    { "object_id": "obj_trash_bin_court", "decal": "mayor_face_small" },
    { "object_id": "obj_water_pump_poso", "decal": "mayor_name_plate" },
    { "object_id": "obj_pothole_patch_01", "decal": "mayor_sign_one_pothole" }
  ],
  "hidden_set": { "id": "mayor_name_counter", "count": 12,
                  "rewards": [ { "at": 12, "effects": [ { "set_flag": "found_all_mayor_names" } ] } ] },
  "city_state_link": { "var": "corruption_level", "scales_density": true }
}
```

Higher `corruption_level` increases the number of placements visible in the world, so the gag also reflects the city state.

### 17.6 Validator and coverage tools
- Validate that every `cultural_ref` has a `pinoy_note_id` that exists, and every note references a valid ref.
- Debug tool: list references per district and report **coverage targets** (3-5 per district, and at least one ambient gag, one mechanic and one dialogue gag).
- Debug toggle: show all references as markers in the world.
- Save: list of discovered ref IDs and unlocked note IDs.

---

## 18. Stats, Skills, Perks and Jobs (`/data/stats/`, `/data/skills/`, `/data/jobs/`)

Supports design brief section 6A. Stats, skills, perks and jobs are all data-driven. The code reads rules from these files; no skill, perk or job is hardcoded.

### 18.1 Stats (`/data/stats/stats.json`)

```json
{
  "min": 1,
  "max": 10,
  "creation": { "baseline": 2, "trait_bonus": 2, "free_points": 4 },
  "trait_to_stat": {
    "masipag": "sipag",
    "palakaibigan": "pakikisama",
    "matalino": "talino",
    "matapang": "tapang"
  },
  "stats": [
    { "id": "sipag", "name_key": "stat.sipag", "tooltip_key": "stat.sipag.tip",
      "effects": [ { "work_performance_bonus_per_point": 2 }, { "energy_cost_reduction_per_point": 0.02 } ] },
    { "id": "diskarte", "name_key": "stat.diskarte", "tooltip_key": "stat.diskarte.tip",
      "effects": [ { "price_discount_per_point": 0.01 }, { "bahala_na_luck_per_point": 0.01 } ] },
    { "id": "pakikisama", "name_key": "stat.pakikisama", "tooltip_key": "stat.pakikisama.tip",
      "effects": [ { "relationship_gain_multiplier_per_point": 0.05 }, { "group_event_bonus_per_point": 0.03 } ] },
    { "id": "talino", "name_key": "stat.talino", "tooltip_key": "stat.talino.tip",
      "effects": [ { "skill_xp_multiplier_per_point": 0.04 }, { "clue_detail_bonus_per_point": 1 } ] },
    { "id": "tapang", "name_key": "stat.tapang", "tooltip_key": "stat.tapang.tip",
      "effects": [ { "peace_loss_reduction_per_point": 0.04 }, { "confrontation_bonus_per_point": 1 } ] },
    { "id": "tibay", "name_key": "stat.tibay", "tooltip_key": "stat.tibay.tip",
      "effects": [ { "needs_decay_reduction_per_point": 0.02 }, { "illness_resistance_per_point": 0.04 } ] }
  ]
}
```

**Growth Points** sources (`/data/stats/growth.json`):

```json
{
  "sources": [
    { "type": "skill_milestone", "levels": [3, 6, 9], "points": 1, "once_per_skill_level": true },
    { "type": "job_promotion", "points": 1 },
    { "type": "major_quest", "points": 1 }
  ],
  "spend": { "cost_per_stat_point": 1, "cannot_exceed_max": true, "respec": "not_allowed" }
}
```

### 18.2 Skills (`/data/skills/skills.json`)

```json
{
  "levels": { "min": 0, "max": 10 },
  "tiers": [
    { "id": "novice", "from": 0, "to": 2 },
    { "id": "apprentice", "from": 3, "to": 4 },
    { "id": "skilled", "from": 5, "to": 6 },
    { "id": "expert", "from": 7, "to": 8 },
    { "id": "master", "from": 9, "to": 10 }
  ],
  "xp_to_next_level": [30, 60, 100, 150, 220, 300, 400, 520, 660, 820],
  "mentor_required_above_level": 6,
  "diminishing_returns": { "full_value_actions_per_day": 3, "reduced_multiplier": 0.25 },
  "rust": { "enabled": false, "after_days_unused": 60, "xp_loss_per_week": 10 },
  "skills": [
    { "id": "cooking", "group": "daily_life", "name_key": "skill.cooking", "linked_stat": "sipag" },
    { "id": "repairs", "group": "daily_life", "name_key": "skill.repairs", "linked_stat": "diskarte" },
    { "id": "haggling", "group": "daily_life", "name_key": "skill.haggling", "linked_stat": "diskarte", "pinoy_note_id": "note_tawad" },
    { "id": "driving", "group": "daily_life", "name_key": "skill.driving", "linked_stat": "tibay" },
    { "id": "persuasion", "group": "social", "name_key": "skill.persuasion", "linked_stat": "pakikisama" },
    { "id": "performance", "group": "social", "name_key": "skill.performance", "linked_stat": "pakikisama" },
    { "id": "organizing", "group": "social", "name_key": "skill.organizing", "linked_stat": "pakikisama" },
    { "id": "tsismis", "group": "social", "name_key": "skill.tsismis", "linked_stat": "pakikisama", "pinoy_note_id": "note_tsismis" },
    { "id": "customer_service", "group": "work", "name_key": "skill.customer_service", "linked_stat": "pakikisama" },
    { "id": "bookkeeping", "group": "work", "name_key": "skill.bookkeeping", "linked_stat": "talino" },
    { "id": "tech", "group": "work", "name_key": "skill.tech", "linked_stat": "talino" },
    { "id": "fishing", "group": "work", "name_key": "skill.fishing", "linked_stat": "tibay" },
    { "id": "first_aid", "group": "work", "name_key": "skill.first_aid", "linked_stat": "talino" },
    { "id": "investigation", "group": "civic", "name_key": "skill.investigation", "linked_stat": "talino" },
    { "id": "bureaucracy", "group": "civic", "name_key": "skill.bureaucracy", "linked_stat": "diskarte" },
    { "id": "media", "group": "civic", "name_key": "skill.media", "linked_stat": "talino" },
    { "id": "disaster_prep", "group": "civic", "name_key": "skill.disaster_prep", "linked_stat": "tibay" }
  ]
}
```

**XP formula (tunable):** `xp = base_xp * (1 + 0.05 * max(0, linked_stat - 3)) * (1 + talino_bonus) * diminishing_multiplier`. Log every XP gain to a debug panel so tuning is easy.

**Skill unlocks (`/data/skills/unlocks/<skill>.json`):**

```json
{
  "skill": "cooking",
  "unlocks": [
    { "level": 1, "grant": [ { "unlock_recipe": "pritong_itlog_rice" } ] },
    { "level": 3, "grant": [ { "unlock_recipe": "sinigang_simple" }, { "unlock_action": "cook_for_neighbors" } ] },
    { "level": 5, "perk_choice": ["lutong_bahay", "mabilis_magluto"] },
    { "level": 7, "grant": [ { "unlock_recipe": "fiesta_platter" } ] }
  ]
}
```

### 18.3 Perks (`/data/skills/perks/<id>.json`)

```json
{
  "id": "lutong_bahay",
  "name_key": "perk.lutong_bahay",
  "desc_key": "perk.lutong_bahay.desc",
  "requires": { "skill_gte": { "skill": "cooking", "value": 5 } },
  "exclusive_with": ["mabilis_magluto"],
  "effects": [
    { "modifier": { "target": "cooked_meal_relationship_bonus", "add": 2 } },
    { "modifier": { "target": "cooked_meal_social_need", "add": 5 } }
  ]
}
```

```json
{
  "id": "connect_the_dots",
  "name_key": "perk.connect_the_dots",
  "requires": { "skill_gte": { "skill": "investigation", "value": 5 } },
  "effects": [ { "unlock_feature": "kuwaderno_link_suggestions" } ]
}
```

### 18.4 Condition keys and effects added for stats, skills and jobs

Add these to the condition and effect engines (sections 1 and 2).

**Conditions**

| Key | Meaning |
|---|---|
| `stat_gte`, `stat_lte` | `{ "stat": "diskarte", "value": 5 }` |
| `skill_gte`, `skill_lte` | `{ "skill": "cooking", "value": 3 }` |
| `has_perk` | Perk id |
| `job` | `{ "id": "carinderia_cook", "rank_gte": 2 }` or `{ "track": "food_service" }` |
| `job_performance_gte` | `{ "job": "carinderia_cook", "value": 70 }` |
| `has_title` | Title id |
| `check` | Skill or stat check, see 18.5 (only in choices and nodes) |

**Effects**

```json
[
  { "add_skill_xp": { "skill": "cooking", "amount": 12 } },
  { "set_skill_level": { "skill": "cooking", "level": 3 } },
  { "add_stat": { "stat": "tapang", "amount": 1 } },
  { "add_growth_points": 1 },
  { "add_perk": "lutong_bahay" },
  { "start_job": { "id": "carinderia_dishwasher" } },
  { "promote_job": { "track": "food_service" } },
  { "quit_job": { "track": "food_service" } },
  { "fire_from_job": { "track": "food_service", "reason_key": "job.fired.late" } },
  { "add_job_performance": { "job": "carinderia_cook", "amount": 5 } },
  { "add_title": "suki_ng_palengke" },
  { "add_pesos": 120 }
]
```

### 18.5 Checks (soft, seeded)

Used inside dialogue choices, quest objectives and events.

```json
{
  "text_key": "pc.find_workaround",
  "requires": { "stat_gte": { "stat": "diskarte", "value": 4 } },
  "check": {
    "id": "permit_workaround_01",
    "skill": "bureaucracy",
    "stat": "diskarte",
    "difficulty": 4,
    "modifiers": [
      { "when": { "flag": "knows_clerk_name" }, "add": 1 },
      { "when": { "need_lt": { "need": "energy", "value": 30 } }, "add": -2 }
    ],
    "show_label": true,
    "retry": { "after_days": 2, "or_if_score_improves": true },
    "success": [ { "add_clue": "stamp_source" }, { "add_skill_xp": { "skill": "bureaucracy", "amount": 8 } } ],
    "fail_forward": [ { "add_debt": { "direction": "owed_by_player", "npc": "clerk_mario", "size": "small" } }, { "add_skill_xp": { "skill": "bureaucracy", "amount": 3 } } ]
  }
}
```

**Formula (tunable):** `score = skill_level + floor(stat / 2) + sum(modifiers)`, `chance = clamp(0.5 + 0.08 * (score - difficulty), 0.05, 0.95)`. Labels: Risky below 0.35, Even up to 0.55, Likely up to 0.8, Safe above. Roll with the seeded RNG so reloading does not change the result.

**Design rule (validator-enforced):** for every goal in a quest web, at least two routes use different skills or stats, **and** at least one route has no skill or stat requirement (a relationship, favor or Influence route). Fail-forward blocks are required for every `check`.

### 18.6 Mentors and teaching (in NPC files)

Add these optional fields to an NPC file:

```json
{
  "skills": { "cooking": 9, "customer_service": 6, "haggling": 5 },
  "teaches": [
    {
      "skill": "cooking",
      "up_to_level": 9,
      "requires": { "npc_relationship": { "npc": "dante_lucero", "gte": 20 } },
      "cost": { "pesos": 50, "or_favor": true },
      "lesson": { "duration_min": 90, "xp": 40, "available": { "day_type": "weekday", "time_between": ["15:00", "17:00"] } }
    }
  ]
}
```

### 18.7 Jobs (`/data/jobs/<track>.json`)

```json
{
  "track": "food_service",
  "name_key": "track.food_service",
  "boss_npc": "dante_lucero",
  "location": "lucero_carinderia",
  "faction_lean": { "residents": 1, "business": 1 },
  "economy_link": { "var": "economic_health", "hire_threshold": 30, "hours_cut_below": 25 },
  "ranks": [
    {
      "id": "carinderia_dishwasher",
      "rank": 1,
      "name_key": "job.dishwasher",
      "requires": { "flag": "has_barangay_clearance" },
      "shift": [ { "day_type": "weekday", "from": "10:00", "to": "16:00" } ],
      "pay_per_shift": 120,
      "skill_xp_per_shift": { "cooking": 6, "customer_service": 3 },
      "need_cost_per_shift": { "energy": 25, "hunger": 10 },
      "work_actions": ["wash_dishes", "clear_tables"],
      "per_shift_effects": [ { "faction_delta": { "id": "residents", "amount": 1 } } ]
    },
    {
      "id": "carinderia_cook",
      "rank": 2,
      "name_key": "job.cook",
      "requires": { "all": [ { "skill_gte": { "skill": "cooking", "value": 3 } }, { "npc_relationship": { "npc": "dante_lucero", "gte": 20 } } ] },
      "promotion_from": "carinderia_dishwasher",
      "promotion_rules": { "min_avg_performance": 70, "over_shifts": 5, "needs_vacancy": true },
      "shift": [ { "day_type": "weekday", "from": "08:00", "to": "17:00" } ],
      "pay_per_shift": 220,
      "skill_xp_per_shift": { "cooking": 12, "haggling": 3 },
      "work_actions": ["cook_orders", "manage_stock"],
      "on_promote": [ { "add_growth_points": 1 }, { "add_trust": 1 } ]
    }
  ],
  "performance": {
    "base": 50,
    "per_shift_modifiers": [
      { "stat_bonus": { "stat": "sipag", "per_point": 2 } },
      { "skill_bonus": { "skill": "cooking", "per_level": 3 } },
      { "when": { "need_lt": { "need": "energy", "value": 30 } }, "add": -15 },
      { "when": { "need_lt": { "need": "hunger", "value": 20 } }, "add": -8 },
      { "when": { "flag": "arrived_late_today" }, "add": -10 }
    ],
    "boss_opinion_weight": 0.2
  },
  "work_events": [
    {
      "id": "rude_customer",
      "chance": 0.25,
      "text_key": "workevent.rude_customer",
      "choices": [
        { "text_key": "pc.stay_calm", "check": { "skill": "customer_service", "difficulty": 3, "success": [ { "add_job_performance": { "job": "$current", "amount": 4 } } ], "fail_forward": [ { "add_job_performance": { "job": "$current", "amount": -3 } } ] } },
        { "text_key": "pc.call_boss", "effects": [ { "relationship_delta": { "npc": "dante_lucero", "amount": 1 } } ] },
        { "text_key": "pc.snap_back", "requires": { "stat_gte": { "stat": "tapang", "value": 4 } }, "effects": [ { "add_job_performance": { "job": "$current", "amount": -6 } }, { "add_memory": { "npc": "dante_lucero", "tag": "snapped_at_customer" } } ] }
      ]
    }
  ],
  "conflicts_of_interest": [
    {
      "id": "dante_asks_to_hide_receipts",
      "when": { "all": [ { "job": { "id": "carinderia_cook", "rank_gte": 2 } }, { "flag": "shakedown_pressure_on_dante" } ] },
      "text_key": "workevent.hide_receipts",
      "options": ["help_hide", "refuse", "report_to_organizers"]
    }
  ],
  "on_fired": [ { "add_memory": { "npc": "dante_lucero", "tag": "fired_player" } }, { "add_trust": -2 } ],
  "on_quit": [ { "add_memory": { "npc": "dante_lucero", "tag": "player_quit" } } ]
}
```

**Job rules for the AI**
- One main job slot and one gig slot at a time (`max_main_jobs: 1`, `max_gigs: 1` in `/data/jobs/rules.json`).
- Shifts are time blocks like NPC schedules; the player should be able to skip or be late (with penalty).
- Promotion uses the vacancy system (data templates section 13): when a rank is open, the best-performing eligible candidate gets it, and the player competes with an NPC candidate.
- Job changes alter city state through the effects defined per job, and `economic_health` thresholds can close or open jobs.
- Gigs are small repeatable jobs with no ranks (`/data/jobs/gigs/<id>.json`: pay, duration, skill XP, requirements).
- The 11 starter tracks are listed in design brief section 6A.4; the slice only needs `food_service` and one gig.

### 18.8 Titles (`/data/titles/<id>.json`)

```json
{
  "id": "suki_ng_palengke",
  "name_key": "title.suki_ng_palengke",
  "requires": { "all": [ { "skill_gte": { "skill": "haggling", "value": 5 } }, { "faction": { "id": "residents", "gte": 30 } } ] },
  "effects": [ { "modifier": { "target": "market_prices", "multiply": 0.95 } } ],
  "npc_address_change": { "market_vendors": "suki" }
}
```

Titles change how NPCs address and treat the player and give small passive bonuses.

### 18.9 Player save additions

```json
{
  "stats": { "sipag": 4, "diskarte": 2, "pakikisama": 2, "talino": 3, "tapang": 2, "tibay": 3 },
  "growth_points": 1,
  "skills": { "cooking": { "level": 2, "xp": 40 }, "haggling": { "level": 1, "xp": 12 } },
  "perks": ["lutong_bahay"],
  "titles": [],
  "jobs": {
    "main": { "id": "carinderia_cook", "performance": 66, "recent_shifts": [70, 62, 68], "days_employed": 21 },
    "gig": null,
    "history": ["carinderia_dishwasher"]
  },
  "check_log": [ { "id": "permit_workaround_01", "day": 14, "result": "fail_forward" } ]
}
```

Not yet written by SaveManager (scripts/save/save_manager.gd, Step 19): no GameState fields exist yet for stats/growth_points/skills/perks/titles/jobs/check_log — see docs/wiki/open-questions.md.

### 18.10 Validator and tools
- Validate that every `linked_stat` exists, every skill referenced exists, every perk and recipe in unlocks exists, every job rank references a valid boss and location, and every `check` has `fail_forward`.
- **Web-routing validator:** warn if a quest goal is reachable only by one skill or stat, or has no no-requirement route.
- **Debug panel:** set stats and skill levels, add XP and see the XP breakdown, force job promotion or firing, show a check's score and chance before rolling.
- **Telemetry (local):** log which stats and skills players use to cross quest webs, so you can balance later.

## 19. Tutorial Steps (`/data/tutorial/tutorial_steps.json`) — added Step 20

A single file, `{ "steps": [ ... ] }`, listing the in-world tutorial prompts shown in order (movement, interaction, needs, Kuwaderno, routines). Each step:

```json
{
  "id": "move",
  "text_key": "tutorial.move",
  "glyph_action": "move_up",
  "complete_on": { "input": true }
}
```

- `id` (string, required, unique, snake_case): referred to by the save shape's `tutorial.completed_steps`.
- `text_key` (string, required): must resolve in `/data/text/en.json`.
- `glyph_action` (string, optional): an InputMap action name, shown as a glyph next to the prompt (reuses the Step 3 text-glyph approach, no icon table). Empty/absent means no glyph.
- `complete_on` (object, required): exactly one of:
  - `{ "input": true }` — completes the first time ANY movement input action (`move_up`/`move_down`/`move_left`/`move_right`) is pressed.
  - `{ "event": "<EventBus signal name>" }` — completes the first time that EventBus signal fires at all (any arguments), e.g. `interact_target_changed`, `need_changed`, `kuwaderno_opened`, `npc_block_changed`.

Steps are shown one at a time, in file order, skipping any whose `id` is already in the save's `tutorial.completed_steps` (so a reload/Continue never re-shows a finished step). Persisted in the save shape (section 15) as `tutorial: { "completed_steps": ["move", "interact"] }`.

---

## 20. Shops and Economy (`/data/shops/<id>.json`, `/data/rules/economy.json`) — mechanics addendum A

Item `type` is one of `food`, `document`, `furniture`, `tool`, `gift`, `material`. Consumables follow the sachet rule (smallest realistic unit).

### 20.1 Shop

```json
{
  "id": "sari_sari_pacing",
  "name_key": "shop.sari_sari_pacing",
  "owner_npc": "lola_pacing",
  "location": "sari_sari_store",
  "open_hours": ["06:00", "21:00"],
  "stock": [
    { "item": "shampoo_sachet", "price": 8, "qty": 10, "restock": { "rule": "daily", "qty": 10 } },
    { "item": "pandesal_bag", "price": 20, "qty": 5, "restock": { "rule": "on_flag", "flag": "bakery_delivery", "qty": 5 } }
  ],
  "haggle": { "difficulty": 3, "discount_pct": 10, "fail_forward": [ { "relationship_delta": { "npc": "lola_pacing", "amount": -1 } } ] },
  "suki": { "npc": "lola_pacing", "tier_gte": "friend", "discount_pct": 5 },
  "buys_types": []
}
```

`restock.rule`: `daily`, `weekly`, `on_flag`, `never`. Numbers above are examples, not approved values. `haggle` is a section 18.5 check with `skill: haggling`, `stat: diskarte` implied.

### 20.2 New conditions and effects

| Condition | Shape |
|---|---|
| `pesos_gte`, `pesos_lte` | `{ "value": 100 }` |
| `item_count_gte` | `{ "id": "shampoo_sachet", "value": 2 }` |

```json
[ { "remove_item": { "id": "shampoo_sachet", "qty": 1 } }, { "remove_pesos": 50 }, { "open_shop": "sari_sari_pacing" } ]
```

### 20.3 Economy rules (`/data/rules/economy.json`)

```json
{ "rent": { "npc": "lola_pacing", "due_day_of_month": 1, "amount": 0, "debt_note_key": "debt.rent" } }
```

`amount` is OPEN (0 placeholder). Save adds `player.pesos`, `player.inventory`, `shops`, `economy.last_rent_month` (save `version` 2).

---

## 21. Relationships and Social Actions — mechanics addendum B

### 21.1 NPC file additions

```json
"social": { "start_relationship": 0, "elder": true, "liked_tags": ["sweets", "radio"], "disliked_tags": ["gossip_rag"] }
```

### 21.2 Social actions (`/data/rules/social_actions.json`)

```json
{
  "actions": [
    {
      "id": "joke",
      "label_key": "act.joke",
      "requires": {},
      "base_delta": 0,
      "social_need": 0,
      "check": { "stat": "pakikisama", "difficulty": 3, "success": [], "fail_forward": [] },
      "trait_modifiers": [ { "trait": "bitter", "gte": 0.7, "mult": 0.5 } ],
      "memory_modifiers": [ { "tag": "lied_to_her", "add": -2 } ],
      "on_success_memory": ""
    }
  ]
}
```

Action ids: `chat`, `joke`, `compliment`, `gift`, `mano_po` (`requires` the NPC `elder` flag), `ask_rumor`, `offer_help`. Numeric values are OPEN placeholders.

### 21.3 Tiers (`/data/rules/relationship_tiers.json`)

```json
{ "tiers": [ { "id": "hostile", "min": -100 }, { "id": "wary", "min": 0 }, { "id": "stranger", "min": 0 }, { "id": "acquaintance", "min": 0 }, { "id": "friend", "min": 0 }, { "id": "close", "min": 0 } ] }
```

Order is fixed; `min` values other than -100 are OPEN.

### 21.4 New conditions and effects

| Condition | Shape |
|---|---|
| `relationship_tier` | `{ "npc": "lola_pacing", "gte": "friend" }` (or `lte`) |
| `social_action_done_today` | `{ "npc": "lola_pacing", "action": "joke" }` |
| `memory` | `{ "npc": "...", "tag": "..." }` (already used in section 7; now listed) |

```json
[ { "add_memory": { "npc": "lola_pacing", "tag": "made_her_laugh", "weight": 1, "public": false } } ]
```

Save adds `npcs.<id>.last_interaction_day`, `actions_today`, `known_likes`.

---

## 22. Furniture and Rooms (`/data/furniture/`, `/data/rooms/`) — mechanics addendum C

### 22.1 Furniture

```json
{
  "id": "foam_bed_single",
  "name_key": "furn.foam_bed_single",
  "category": "bed",
  "footprint": [2, 4],
  "placement": "floor",
  "price": 0,
  "comfort": 0,
  "style_tags": ["cozy"],
  "surface": false,
  "actions": [
    { "id": "sleep", "label_key": "act.sleep", "duration_min": 480, "needs": [ { "need": "energy", "amount": 80 } ], "comfort_scaled": true }
  ]
}
```

`footprint` is `[width, depth]` in 0.5 m cells. `placement`: `floor`, `wall`, `surface`. `actions` reuse the `data/objects/*.json` action format plus optional `comfort_scaled`. `price`/`comfort` values are OPEN.

### 22.2 Room

```json
{
  "id": "player_room",
  "name_key": "room.player_room",
  "bounds": { "origin": [0.0, 0.0], "size_cells": [8, 10] },
  "cell_size_m": 0.5,
  "door_cells": [ [0, 4], [0, 5] ],
  "wall_cells": "perimeter",
  "max_furniture": 0
}
```

`max_furniture: 0` means use the `BuildTuning` default (OPEN).

### 22.3 New conditions and effects

| Condition | Shape |
|---|---|
| `owns_room` | `"player_room"` |
| `room_has_furniture_tag` | `{ "room": "player_room", "tag": "cozy", "gte": 2 }` |

```json
[ { "grant_room": "player_room" }, { "give_furniture": { "id": "foam_bed_single", "qty": 1 } } ]
```

Save adds `owned_rooms` and `rooms.<id>` `{ "furniture": [ { "instance_id": "player_room__foam_bed_single__1", "furniture_id": "foam_bed_single", "cell": [1, 1], "rotation": 0 } ], "next_instance_n": 2 }`.

---

## 23. Mini-Activities (`/data/activities/<id>.json`) — mechanics addendum D

```json
{
  "id": "cook_simple_meal",
  "name_key": "activity.cook_simple_meal",
  "requires": { "has_item": "rice_tingi" },
  "duration_min": 30,
  "needs": [ { "need": "hunger", "amount": 0 } ],
  "skill_xp": { "cooking": 0 },
  "reward": [ { "remove_item": { "id": "rice_tingi", "qty": 1 } } ],
  "check": null,
  "play": { "mode": "instant", "scene": "" }
}
```

`play.mode`: `instant` or `scene` (scene interface OPEN). If `check` is present it must include `fail_forward`. New condition `activity_done` (`{ "id": "...", "count_gte": 1 }`), new effect `start_activity` (id). Save adds `activities.counts`.

---

## 24. Mechanics Lab Scenarios (`/data/debug/lab_scenarios.json`) — debug only

Loaded only in debug builds (DataRegistry scans `data/debug/` in all builds, but `LabScenarioRunner` is never instantiated in release). Never referenced in gameplay saves or production data.

```json
{
  "id": "lab_scenarios",
  "placeholder_tabs": { "economy": 22, "people": 23, "build": 26, "activities": 27 },
  "scenarios": [
    {
      "id": "needs_set_and_clamp",
      "name_key": "lab.scn.needs_set_and_clamp",
      "requires_system": "needs",
      "setup":   [ { "set_need": { "need": "hunger", "value": 150 } } ],
      "actions": [ { "jump_hours": 1 } ],
      "asserts": [ { "need_lte": { "need": "hunger", "value": 100 } } ]
    }
  ]
}
```

**Setup verbs:** `set_need { need, value }` — sets a need directly, respecting Needs clamping (0..100).

**Action verbs:** `jump_hours N` — calls `GameClock.jump_hours(N)`.

**Assert verbs** (reuse condition language where possible):
- `need_lte { need, value }` — passes if `Needs.get_value(need) <= value`
- `need_gte { need, value }` — passes if `Needs.get_value(need) >= value`

**`requires_system`**: one of `needs`, `economy`, `jobs`, `relationships`, `build_mode`, `activities`. If the system is not yet implemented, the scenario reports SKIP instead of FAIL.

**Result flow:** `LabScenarioRunner` emits `EventBus.lab_scenario_result(id, passed, detail)` after each run; `EventLog` records it automatically. Results also appear in the Lab's log panel.

Scenarios supplement, never replace, unit tests in `tests/`. Which scenarios ship with each step is noted in that step's plan.
