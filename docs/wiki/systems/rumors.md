# Spec card: rumors

## Purpose
Rumors spread through gossip, radio and social media; the player can start, stop or correct them. Feeds discoverable NPCs, side content and the information-climate city-state variable.

## Data files and schema sections
`/data/rumors/<id>.json`, schema at data-templates section 14: `id`, `text_key`, `truth` (example value `partly_true`; full enum OPEN), `start_locations`, `spread_rate` (example `0.3`), `channels` (weights per channel, example `{ gossip: 1.0, radio: 2.0, social_media: 3.0 }`), `effects_when_believed` (effects array), `can_be_corrected_by` (list of correction IDs).
Discoverable NPC example, `/data/npcs/jeepney_barker_manong_ben.json` (section 3.1): `discovery: { hints, appear_when, locations, reveal_effect }` and `unlock_on_favor: { quest, reward }`, `services: [ { id, cost, stops } ]`.

## Rules and numbers
- Rumors spread via gossip, radio, social media (design brief 6.5); channel weights multiply `spread_rate` (section 14).
- Believing a rumor applies `effects_when_believed`; a correction in `can_be_corrected_by` stops it (prompt sequence Step 17).
- Media NPC channels with different reach/reliability: Ate Weng (Radyo Ilog), vlogger Bimbo, student journalist Nico.
- Discoverable QoL NPCs (section 3.1) surface via rumor-driven `discovery.hints` + `appear_when` condition; an `unlock_on_favor` quest grants a `services` entry (e.g. `jeepney_fast_travel`).
- Demo requirement (Step 17): three sample rumors, one leading to discovering Manong Ben with working fast travel between three stops.
- Saved with the game as part of the save data shape (see systems/save-load.md).

## Interfaces
- Pure logic: `RumorLogic` (scripts/rumors/rumor_logic.gd, static): `spread_step(reach, spread_rate, channels, active_channels) -> float`
  (reach + spread_rate * sum of `channels[c]` for every `c` in `active_channels`, clamped 0..1), `is_corrected(rumor_data, correction_id) -> bool`
  (whether correction_id is in `can_be_corrected_by`).
- Autoload `RumorSystem` (scripts/rumors/rumor_system.gd, registered after GameState/EffectRunner): `start_rumor(id)` (the `start_rumor`
  effect; warns and no-ops for an unknown rumor id), `believe(id)` (runs `effects_when_believed` then marks believed, idempotent),
  `correct(id, correction_id)` (stops further spread/belief if correction_id is in `can_be_corrected_by`, else warns and no-ops). On
  every `EventBus.hour_changed`, ticks every started, not-yet-corrected/believed rumor's reach up via `RumorLogic.spread_step`,
  treating **every** channel the rumor declares as always "active" (no radio/social-media broadcast simulation exists yet — a channel's
  weight just scales how fast that rumor spreads once started), and calls `believe` once reach reaches 1.0.
- GameState (scripts/core/game_state.gd) owns the raw `rumors` Array (`{id, reach, believed, corrected}`) and `unlocked_services` Array,
  mutated only via `start_rumor`/`set_rumor_reach`/`believe_rumor`/`correct_rumor`/`unlock_service` (each emits the matching EventBus
  signal: `rumor_started`/`rumor_spread`/`rumor_believed`/`rumor_corrected`/`service_unlocked`).
- `EffectRunner`'s `start_rumor` (payload: a rumor id string) and `unlock_service` (payload: a service id string) effects are live.
  A new `ConditionEvaluator` key `service_unlocked` (payload: a service id string) checks `GameState.is_service_unlocked`.
- Hearing mechanism (Decision, docs/wiki/plans/step-17.md): reuses the existing dialogue choice system — no new rumor-mill prop. Step 17's
  demo rumor is heard via a new choice in `lola_pacing_intro.json`'s menu (`pc.ask_jeepney_news`) whose `effects` is `{"start_rumor":
  "rumor_barker_knows_all_routes"}`. Believing it (`effects_when_believed`) sets the flag `heard_barker_rumor`.
- Discoverable NPC (`/data/npcs/jeepney_barker_manong_ben.json`, section 3.1): `starting_state: "hidden"`. Pure logic
  `DiscoveryLogic.should_reveal(npc_data, current_location_id, matcher)` (scripts/npc/discovery_logic.gd, static): true when
  current_location_id is in `discovery.locations` and `discovery.appear_when` passes. `NpcDirector` (scripts/npc/npc_director.gd)
  listens to `EventBus.location_entered` and, for every `hidden` NPC with a `discovery` field not yet revealed (GameState flag
  `discovered_<npc_id>`, reused rather than a new save field), reveals it: `set_flag`, `set_npc_state(..., "active")`, runs
  `discovery.reveal_effect` once. `NpcDirector` also listens to `EventBus.quest_state_changed`: once the quest/web id named in an
  NPC's `unlock_on_favor.quest` reaches `"done"`, runs that NPC's `unlock_on_favor.reward` exactly once (GameState flag
  `favor_done_<npc_id>`). Step 17's favor quest is the web `barker_lost_coin_purse` (3 quest_node routes:
  `barker_purse_shortcut_tricycle`/`barker_purse_longcut_poso`/`barker_purse_sidedoor_store`, `min_nodes_to_clear: 1`), whose reward is
  `{"unlock_service": "jeepney_fast_travel"}`.
- Autoload `FastTravel` (scripts/world/fast_travel.gd, registered after GameState/EffectRunner): `get_service(id)` (scans `data/npcs`
  for a `services[]` entry with that id), `can_travel(service_id, stop_id)` (service unlocked + stop_id in its `stops`), `travel(stop_id,
  service_id = "jeepney_fast_travel")` (emits `EventBus.fast_travel_requested(stop_id)`; a district script, e.g.
  `scripts/districts/tabing_ilog_test.gd`, handles the actual teleport the same way it already handles `debug_teleport_requested`).
  Travel is free (Decision: no pesos cost gating, no economy system exists yet). The in-dialogue stop list
  (`data/dialogue/jeepney_barker_manong_ben_intro.json`'s `travel_menu` node) is a normal focus-navigable `choices[]` array whose
  `choice_id`s are `"travel:<stop_id>"`; `FastTravel` listens to the same `EventBus.quest_choice_made` signal `DialogueRunner` already
  emits for any choice with a `choice_id`, and dispatches on that prefix — no new UI was built.
- Step 17's 3 sample rumors: `rumor_barker_knows_all_routes` (leads to discovering Manong Ben), `rumor_poso_water_cutoff`,
  `rumor_store_credit_ending` (all in `/data/rumors/`).

## Required tests
- Hearing a rumor, then finding and completing Manong Ben's favor unlocks his fast-travel service (Step 17 test;
  tests/unit/test_manong_ben_flow.gd).
- A correction in `can_be_corrected_by` stops the rumor's spread/effects (tests/unit/test_rumor_system.gd).
- Rumor state persists through save/load (not yet — `rumors`/`unlocked_services` are not yet in the save shape; see save-load.md).
- Channel weights scale spread correctly (radio/social_media spread faster than gossip per the 1.0/2.0/3.0 example;
  tests/unit/test_rumor_logic.gd).

## Source refs
- docs/design/UGNAYAN_data_templates.md sections 3.1 (discoverable NPC), 14 (rumors)
- docs/design/UGNAYAN_design_brief.md section 6.5
- docs/design/UGNAYAN_prompt_sequence.md Prompt 17 (Discoverable QoL NPC and rumors)
