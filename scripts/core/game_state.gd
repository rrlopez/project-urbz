class_name GameStateAutoload
extends Node
## Autoload. Holds and saves/loads the player's and world's runtime state:
## world flags, Community Trust/Influence, faction standings, city variables,
## inventory, clues, and the seeded RNG used for `chance` conditions and
## checks (D16.6: determinism — reload must not change outcomes). No
## clamping ranges are invented here for trust/influence/faction/city; see
## docs/wiki/open-questions.md.

## Named boolean world flags, e.g. {"met_kapitan_gar": true}.
var flags: Dictionary = {}
## Player Community Trust.
var trust: int = 0
## Player Influence.
var influence: int = 0
## Faction id -> standing value.
var factions: Dictionary = {}
## City variable id -> float value.
var city: Dictionary = {}
## Item id -> quantity held.
var inventory: Dictionary = {}
## Collected clue ids -> true.
var clues: Dictionary = {}
## Seed for the deterministic RNG (next_roll); default until save-load exists.
var rng_seed: int = 1
## Number of rolls taken so far this session; advances the RNG seed input.
var roll_counter: int = 0

## Sets flag_id to value (true by default) and emits EventBus.flag_set.
func set_flag(flag_id: String, value: bool = true) -> void:
	flags[flag_id] = value
	get_node("/root/EventBus").flag_set.emit(flag_id, value)

## Returns true if flag_id is set to true.
func has_flag(flag_id: String) -> bool:
	return bool(flags.get(flag_id, false))

## Adds qty of item_id to the inventory (qty may be negative; floors at 0).
func add_item(item_id: String, qty: int) -> void:
	var new_count: int = maxi(0, item_count(item_id) + qty)
	inventory[item_id] = new_count

## Returns how many of item_id the player holds (0 if none).
func item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

## Returns the standing of faction_id, or 0 if unknown.
func get_faction(faction_id: String) -> int:
	return int(factions.get(faction_id, 0))

## Returns the value of city variable var_id, or 0.0 if unknown.
func get_city(var_id: String) -> float:
	return float(city.get(var_id, 0.0))

## Sets city variable var_id to value and emits EventBus.city_var_changed.
func set_city(var_id: String, value: float) -> void:
	city[var_id] = value
	get_node("/root/EventBus").city_var_changed.emit(var_id, value)

## Returns a deterministic, reproducible float in [0,1): seeds a fresh
## RandomNumberGenerator from hash([rng_seed, roll_counter]), then advances
## roll_counter so the next call yields a different value with the same seed.
func next_roll() -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, roll_counter])
	roll_counter += 1
	return rng.randf()

## Resets all runtime state to defaults (used by tests and new-game start).
func reset() -> void:
	flags = {}
	trust = 0
	influence = 0
	factions = {}
	city = {}
	inventory = {}
	clues = {}
	rng_seed = 1
	roll_counter = 0
