# UGNAYAN: Mechanics Addendum

> Companion to `UGNAYAN_design_brief.md` and `UGNAYAN_data_templates.md`. Specifies mechanics the earlier docs left out: economy and inventory (A), relationships and social actions (B), build mode and furniture (C), mini-activity framework (D), collectibles, Pinoy Notes and photo mode (E), Mechanics Lab (F). Data shapes are in data templates sections 20-23. Anything not decided by the user is marked **OPEN** and collected in section G. No code here.

Conventions: all tunable numbers live in Godot `Resource` files (`resources/tuning/*.tres`), like the existing `ClockTuning`. A value written `OPEN` has no approved number yet; implementation uses a clearly labelled placeholder and logs it in `docs/wiki/open-questions.md`. Conditions and effects use sections 1, 2 and 18.4 of the templates; new keys are listed per mechanic. All input uses InputMap action names; every menu is focus-navigable.

---

## A. Economy and Inventory

**Purpose.** Give needs, jobs and relationships a shared currency. Money is tight and small: you buy one sachet, not a bottle.

**Data schema.** Items: templates section 10, with `type` restricted to `food`, `document`, `furniture`, `tool`, `gift`, `material`. Shops: templates section 20 (`/data/shops/<id>.json`). Rent: an entry in `/data/rules/economy.json` (section 20.3).

**Rules and numbers** (`EconomyTuning`):
- Currency is pesos, integer, never negative. A purchase that would go negative is refused. Starting pesos: OPEN.
- Inventory is a dict `item_id -> qty`. Stackable items share one entry; non-stackable items have qty capped at 1 per id. Max stack size and inventory capacity: OPEN.
- **Sachet rule (design rule, validator-checked as a warning):** consumables are sold in the smallest realistic unit (sachet shampoo, a single candy, tingi rice). Shop food and toiletry entries should be single-use items; bulk packs only where the design asks.
- Shops sell from a stock list with price, quantity and restock rule (`daily`, `weekly`, `on_flag`, `never`). Restock time of day: OPEN. Sell-back to shops: OPEN (only furniture has a decided sell rate, see C).
- **Haggling:** at the shop counter the player may haggle once per item per shop visit. It is a section 18.5 check using skill `haggling` and stat `diskarte`. Success applies a discount; `fail_forward` sells at full price and adds a small effect (e.g. vendor memory tag or relationship -1, set per shop). Discount size and difficulty per shop: OPEN (set in shop data, defaults in `EconomyTuning`).
- **Income:** job pay (`add_pesos` from section 18 job shifts) and quest/gig rewards. Pay timing follows section 18 jobs.
- **Rent:** on day 1 of each in-game month at 00:00, an `add_debt` of direction `owed_by_player` to `lola_pacing` is created with the rent amount. Paying uses the existing Kuwaderno debt flow, deducting pesos. Month length, rent amount and late consequences: OPEN.
- Suki discounts from relationship tiers (B) stack with haggling. Stacking order and cap: OPEN.

**New condition keys:** `pesos_gte`, `pesos_lte` (`{ "value": n }`), `item_count_gte` (`{ "id": "...", "value": n }`).
**New effects:** `remove_item` (`{ "id": "...", "qty": n }`), `remove_pesos` (n, refused if insufficient, returns false to the runner), `open_shop` (shop id).
(`add_pesos`, `give_item`, `has_item`, `need_delta` already exist.)

**UI and input.** Shop panel: list of stock rows (name, price, owned qty), buy/haggle buttons; `ui_up/ui_down` to move, `ui_accept` to buy, a dedicated `haggle` action (new InputMap action, keyboard + controller face button) to haggle, `ui_cancel` to close. Pesos shown in the HUD. **Inventory tab** in the Kuwaderno: items grouped by type, `use` on usable items (food, gift to a nearby NPC goes through B instead).

**Signals** (EventBus): `pesos_changed(new_amount: int, delta: int)`, `item_added(id, qty)`, `item_removed(id, qty)`, `shop_opened(shop_id)`, `shop_closed(shop_id)`, `purchase_made(shop_id, item_id, qty, price)`, `haggle_resolved(shop_id, item_id, success: bool)`, `rent_due(amount, debt_number)`.

**Save fields.** `player.pesos` (int), `player.inventory` (dict), `shops.<id>` `{ "stock": {item: qty}, "last_restock_day": n, "haggled_today": [item ids] }`, `economy.last_rent_month` (int). Save `version` bumps to 2 with a migration that adds these with defaults.

**Required tests.** Buy with enough / not enough pesos; stack merge and non-stackable cap; restock each rule type; haggle success and fail_forward with seeded RNG (reload gives same result); once-per-visit haggle limit; rent debt created exactly once on day 1 and not on reload; pay rent removes pesos and clears the debt; new condition keys and effects in ConditionEvaluator/EffectRunner; save v1 -> v2 migration; validator rejects unknown item type, unknown item id in shop stock, negative price.

**Manual checklist.**
1. HUD shows pesos after New Game.
2. Buy a sachet at a shop with keyboard only; pesos drop, Inventory tab shows it.
3. Same with controller only.
4. Try to buy with too few pesos: refused with a message.
5. Haggle succeeds/fails; second haggle on same item refused.
6. Reload before haggling: same outcome.
7. Advance clock to day 1 of a month: rent debt appears in the Kuwaderno.
8. Pay rent from the Kuwaderno; pesos and debt update.
9. Eat a food item from Inventory; hunger rises.
10. Save, quit, load: pesos, inventory, shop stock restored.

---

## B. Relationships and Social Actions

**Purpose.** Make the city's people individually knowable; relationships open topics, discounts, mentoring and favors.

**Data schema.** Existing `npc_relationship` condition and `relationship_delta` effect stay. NPC files gain `social` (templates section 21.1). Action definitions in `/data/rules/social_actions.json` (21.2), tiers in `/data/rules/relationship_tiers.json` (21.3).

**Rules and numbers** (`RelationshipTuning`):
- Relationship per NPC: integer, clamped -100..100. Starting value per NPC from NPC file (default OPEN).
- Tiers, low to high: `hostile`, `wary`, `stranger`, `acquaintance`, `friend`, `close`. Tier boundaries: OPEN (stored in `relationship_tiers.json`).
- Social actions appear in the existing interaction action list when facing an NPC: `chat`, `joke`, `compliment`, `gift`, `mano_po`, `ask_rumor`, `offer_help`.
  - `joke`: section 18.5 check on stat `pakikisama`, with `fail_forward`.
  - `gift`: opens an inventory picker filtered to `type: gift` (and food, OPEN). Outcome uses the NPC's `liked_tags` / `disliked_tags` against item tags; consumes the item.
  - `mano_po`: shown only if the NPC has `"elder": true`. Ties into the Step 24 cultural reference.
  - `ask_rumor`: uses the rumor system; returns a known rumor of the NPC (selection rule OPEN).
  - `offer_help`: availability and outcome OPEN (likely quest/favor hooks).
- **Diminishing returns:** each repeat of the same action on the same NPC within one game day multiplies the gain by a falloff factor (OPEN); resets at day change. Whether different actions share the falloff: OPEN.
- **Traits and memory** modify outcomes: action defs list `trait_modifiers` (e.g. high `bitter` reduces compliment gain; `refuse_gifts` modifier blocks gifts) and `memory_modifiers` (memory tag present adds/subtracts). Successful actions may add a memory tag defined per action.
- **Decay if ignored:** if no interaction for N days, relationship moves toward a resting value by a small amount per day. N, amount and resting value: OPEN. Decay never crosses tier `close` -> below `friend` faster than OPEN (left OPEN).
- **Tier unlocks:** dialogue topics gated with a new `relationship_tier` condition; suki discount (shop data `suki_npc` + tier, percent OPEN); mentoring (section 18.6 gates use tier); favors (`ask_favor` dialogue topics gated by tier).
- **Social need** refills on each successful action by an amount per action (OPEN). Failed actions do not refill it.

**New condition keys:** `relationship_tier` (`{ "npc": "...", "gte": "friend" }`, compares tier order), `social_action_done_today` (`{ "npc": "...", "action": "joke" }`).
**New effects:** `add_memory` (`{ "npc": "...", "tag": "...", "weight": n, "public": bool }`), `set_last_interaction` (internal; normally set by the social system).

**UI and input.** Social actions listed in the existing interact prompt/action menu (`interact` to open, `ui_up/ui_down`, `ui_accept`, `ui_cancel`). Gift picker reuses the Inventory list. Feedback: small floating text or bark, no numbers shown by default (OPEN). **People tab** in the Kuwaderno: one row per met NPC: name, tier label, known likes (revealed when discovered, rule OPEN), last interaction day. Focus-navigable rows.

**Signals.** `relationship_changed(npc_id, new_value, delta)`, `relationship_tier_changed(npc_id, old_tier, new_tier)`, `social_action_performed(npc_id, action_id, success: bool)`, `gift_given(npc_id, item_id, reaction: String)` (`liked`, `neutral`, `disliked`).

**Save fields.** `npcs.<id>.relationship` (exists), `npcs.<id>.last_interaction_day` (int), `npcs.<id>.actions_today` (`{ action_id: count }`, cleared on day change), `npcs.<id>.known_likes` (array of tags). Covered by the save v2 migration.

**Required tests.** Clamp at -100/100; tier mapping at each boundary; each action's success/fail path; diminishing returns and day reset; liked/disliked/neutral gift; mano po hidden for non-elders; trait and memory modifiers change gain; decay after N idle days and none before; Social need refill only on success; new conditions/effects; save round trip.

**Manual checklist.**
1. Face an NPC: social actions appear with keyboard and with controller.
2. Chat twice in one day: second gain is smaller.
3. Next day, gain resets.
4. Joke check shows a label; fail still gives a fail_forward outcome.
5. Give a liked gift and a disliked gift; reactions differ, item consumed.
6. Mano po appears for an elder only.
7. Social need rises after a successful action.
8. People tab shows tier, likes discovered, last interaction.
9. Raise to `friend`: a gated dialogue topic appears; suki price shows at that NPC's shop.
10. Skip an NPC for N days: relationship decays; save/load keeps values.

---

## C. Build Mode and Furniture

**Purpose.** Let the player make owned rooms theirs; comfort and style feed needs and visitors.

**Data schema.** `/data/furniture/<id>.json` (templates 22.1) and `/data/rooms/<id>.json` (22.2). First owned room: `player_room`. Furniture is also an item of `type: furniture` for inventory (stored furniture) and shop purposes.

**Rules and numbers** (`BuildTuning`):
- Applies only to rooms whose id is in `GameState` owned rooms (start: `player_room`). Entering build mode elsewhere is refused.
- Grid: 0.5 m cells. Rotation in 90 degree steps. Footprint is in cells, rotated with the piece.
- Placement types: `floor` (floor cells), `wall` (cells along room bounds marked as wall), `surface` (on a placed furniture piece with a `surface` tag; surface capacity OPEN).
- **Valid placement** requires all of: footprint fully inside room bounds; no overlap with other pieces of the same layer; no footprint on door cells or their clearance (clearance depth OPEN, default 1 cell); a navmesh path exists from the door to the interaction point of every interactive placed item (checked on the room's navmesh after a rebake or a grid path proxy, implementation choice for the architect; OPEN). Invalid placement shows the ghost in an invalid tint and blocks confirm.
- Modes: **Buy** (place from catalog, pesos deducted on confirm), **Move**, **Rotate**, **Store** (to inventory as a furniture item), **Sell** (refund `floor(price * 0.5)`; 0.5 is the `sell_refund_ratio` tunable).
- **Undo** reverts the last single action (including pesos and inventory). One level only.
- Clock pauses while build mode is open (`GameClock` pause), resumes on exit.
- Placed furniture becomes an `Interactable` with a stable id `<room_id>__<furniture_id>__<n>` where `n` is a per-room counter that never reuses numbers. Actions come from the furniture data in the object action format (`data/objects/*.json`).
- **Comfort** scales need recovery: a related action's need amounts are multiplied by `1 + comfort * comfort_scale` (scale OPEN). Comfort value per piece in data (range OPEN). Example: a better bed restores more energy per sleep.
- **Style tags** (e.g. `cozy`, `tidy`, `pinoy_retro`): when an NPC visits the room, tags matching their `liked_tags` / `disliked_tags` (B) apply `relationship_delta` and may add a memory tag. Visit trigger and per-visit cap: OPEN.
- Furniture cap per room: `max_furniture` in room data, default in `BuildTuning` (value OPEN).

**New condition keys:** `owns_room` (room id), `room_has_furniture_tag` (`{ "room": "...", "tag": "...", "gte": n }`).
**New effects:** `grant_room` (room id), `give_furniture` (`{ "id": "...", "qty": n }`, into inventory).

**UI and input.** New InputMap action `build_mode` (keyboard + controller) toggles build mode inside an owned room. A grid cursor moves cell by cell with `move_*` actions (hold to repeat). Mode bar switched with `build_next_mode` / `build_prev_mode` (shoulder buttons). `ui_accept` confirms, `build_rotate` rotates, `build_undo` undoes, `ui_cancel` backs out or exits. Catalog panel (Buy mode) is a focus-navigable list with price and comfort/style tags. Camera behavior in build mode: OPEN (reuse occlusion cutaway API from Step 21A).

**Signals.** `build_mode_entered(room_id)`, `build_mode_exited(room_id)`, `furniture_placed(room_id, instance_id, furniture_id)`, `furniture_moved(...)`, `furniture_rotated(...)`, `furniture_stored(...)`, `furniture_sold(room_id, instance_id, refund)`, `build_action_undone(room_id)`, `placement_validity_changed(valid: bool, reason: String)`.

**Save fields.** `rooms.<room_id>` `{ "furniture": [ { "instance_id", "furniture_id", "cell": [x, z], "rotation": 0|90|180|270 } ], "next_instance_n": n }`, `owned_rooms` (array). Undo history is not saved.

**Required tests.** Snap to 0.5 m; rotation swaps footprint; reject out of bounds, overlap, door clearance, blocked path to an interactive item; wall/surface placement rules; buy/sell (50 percent, floor) and store; undo for each mode; cap enforced; clock paused and resumed; stable ids survive save/load and never reuse numbers; comfort multiplier on bed energy; style-tag visitor delta; save round trip.

**Manual checklist.**
1. Press `build_mode` in `player_room`: clock stops, cursor appears.
2. Press it outside an owned room: refused.
3. Buy and place a chair with keyboard only, then with controller only.
4. Try placing on the door cells or outside bounds: red ghost, cannot confirm.
5. Box in the bed so it is unreachable: placement refused.
6. Rotate, move, store, sell; pesos refund is half.
7. Undo after each mode restores the previous state.
8. Exit; interact with placed furniture; actions work.
9. Sleep in a higher-comfort bed: more energy gained.
10. Save and load: layout identical, clock resumes.

---

## D. Mini-Activities (framework only)

**Purpose.** One data format for small activities (cooking, and one more example later) so each new activity is data plus a small scene, not a new system.

**Data schema.** `/data/activities/<id>.json` (templates section 23).

**Rules and numbers** (`ActivityTuning`): an activity has `requires` (condition), `duration_min` (advances the clock), `needs` (need deltas, same shape as object actions), `skill_xp`, `reward` (effect list, e.g. `add_pesos`, `give_item`), optional `check` (18.5, with `fail_forward`), and `play` (`instant` or `scene` path for a mini-game; scene interface OPEN). Activities are started from an object or NPC action with a new effect `start_activity`. Interruption and partial reward rules: OPEN. Which second example ships with cooking: OPEN.

**New condition keys:** `activity_done` (`{ "id": "...", "count_gte": n }`). **New effects:** `start_activity` (id).

**UI and input.** Start through the existing action list. A summary popup on completion (time spent, XP, needs, reward), dismissed with `ui_accept`. Mini-game scenes must use InputMap actions and work on controller.

**Signals.** `activity_started(id)`, `activity_completed(id, success: bool)`, `activity_cancelled(id)`.

**Save fields.** `activities.counts` (`{ id: n }`). An activity in progress is not saved (save blocked during it, OPEN).

**Required tests.** Requirements gate start; duration advances clock; needs, XP and reward applied once; check success and fail_forward; counts persist; validator rejects missing `fail_forward` or unknown skill.

**Manual checklist.**
1. Start the example activity from its object with keyboard and with controller.
2. Requirements unmet: action hidden or disabled with a reason.
3. Clock advances by the duration.
4. Summary shows XP, needs, reward; values match the data.
5. Repeat: count increments; save/load keeps it.

---

## E. Collectibles, Pinoy Notes and Photo Mode

No new decisions. Collectibles follow `UGNAYAN_world_layout.md` section 6 and the template in 6.1 (with `/data/collectibles/sets.json`); mini-activity and photography mode framing follow section 7. Pinoy Notes follow design brief section 10A and data templates section 17 (implemented in Prompt 24). Spec card: `docs/wiki/systems/collectibles.md`.
- Signals, save fields, photo mode controls, photo storage and Kuwaderno tab layout: OPEN (not specified beyond the sources above).
- Required tests and manual checks are defined when the step is planned, from those sources.

---

## F. Mechanics Lab

Debug-only tabs and self-test scenarios for the mechanics above. See `docs/wiki/mechanics-lab.md`. Excluded from release builds.

---

## G. OPEN items

Economy: starting pesos; max stack and inventory capacity; shop restock time; sell-back of non-furniture items; haggle discount and difficulty defaults; month length, rent amount and late-rent consequences; suki plus haggle stacking order and cap; whether food counts as a gift type.
Relationships: default starting relationship; tier boundaries; diminishing-returns factor and whether it is per action or shared; decay idle days, amount, resting value and floor; Social need refill per action; `ask_rumor` selection rule; `offer_help` behavior; how likes are discovered; whether numbers are shown.
Build: door clearance depth; path-check method (navmesh rebake vs grid proxy); surface capacity; comfort range and scale; visitor trigger and per-visit cap; default furniture cap; build-mode camera; owned rooms beyond `player_room`.
Activities: mini-game scene interface; interruption and partial rewards; saving during an activity; second example activity.
Collectibles/photo mode: signals, save fields, controls, photo storage, Kuwaderno tab layout.
Lab: which scenarios ship first.
Data templates: new sections are numbered 20-23 because section 19 (tutorial steps) already existed.
