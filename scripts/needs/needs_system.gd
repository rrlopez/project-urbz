class_name NeedsAutoload
extends Node
## Autoload (registered as "Needs"). Loads data/rules/needs.json at _ready,
## holds runtime-only need values (reset on launch, D7), decays them by whole
## hours on EventBus.hour_changed (D2), and applies deltas requested via
## EventBus.need_delta_requested (D8). Emits need_changed and
## need_critical_changed. State only; no save/load yet.

const NEEDS_PATH: String = "res://data/rules/needs.json"

## Parsed needs.json "needs" array ({id, start, decay_per_hour, critical, drivers?}).
var defs: Array = []
## Current value per need id, float, clamped 0..100.
var values: Dictionary = {}
## Last known critical state per need id, so need_critical_changed only fires on crossing.
var _critical_state: Dictionary = {}

func _ready() -> void:
	_load_defs()
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.hour_changed.connect(_on_hour_changed)
	event_bus.need_delta_requested.connect(_on_need_delta_requested)

## Loads and parses data/rules/needs.json, setting defs/values/_critical_state from it.
func _load_defs() -> void:
	defs = []
	values = {}
	_critical_state = {}
	if not FileAccess.file_exists(NEEDS_PATH):
		return
	var text: String = FileAccess.get_file_as_string(NEEDS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or not (parsed["needs"] is Array):
		return
	defs = parsed["needs"]
	for def_variant in defs:
		var need_def: Dictionary = def_variant
		var need_id: String = String(need_def.get("id", ""))
		values[need_id] = float(need_def.get("start", 0.0))
		_critical_state[need_id] = is_critical(need_id)

## Returns the current value of need_id, or 0.0 if unknown.
func get_value(need_id: String) -> float:
	return float(values.get(need_id, 0.0))

## Returns the critical threshold of need_id, or 0.0 if unknown.
func get_critical_threshold(need_id: String) -> float:
	for def_variant in defs:
		var need_def: Dictionary = def_variant
		if String(need_def.get("id", "")) == need_id:
			return float(need_def.get("critical", 0.0))
	return 0.0

## Returns true when need_id's current value is at or below its critical threshold.
func is_critical(need_id: String) -> bool:
	return NeedsMath.is_critical(get_value(need_id), get_critical_threshold(need_id))

## Returns all need ids in load order, as declared in needs.json.
func need_ids() -> Array:
	var ids: Array = []
	for def_variant in defs:
		ids.append(String((def_variant as Dictionary).get("id", "")))
	return ids

## Handler for EventBus.hour_changed: decays every need by one hour (scaled by
## ModifierLookup.needs_decay_multiplier if GameState is available) and emits
## need_changed/need_critical_changed for anything that moved or crossed.
func _on_hour_changed(_hour: int) -> void:
	var decay_mult: float = 1.0
	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state != null and game_state.has_method("get_stat"):
		decay_mult = ModifierLookup.needs_decay_multiplier(game_state)
	var new_values: Dictionary = _apply_decay_with_mult(values, defs, 1, decay_mult)
	_apply_new_values(new_values)

## Applies decay for `hours` game-hours scaled by `mult` (1.0 = normal, 0.5 = half).
## Returns a new values Dictionary with all needs decayed and clamped.
func _apply_decay_with_mult(vals: Dictionary, def_list: Array, hours: int, mult: float) -> Dictionary:
	var result: Dictionary = vals.duplicate()
	for def_variant in def_list:
		var need_def: Dictionary = def_variant
		var need_id: String = String(need_def.get("id", ""))
		if not result.has(need_id):
			continue
		var decay_per_hour: float = float(need_def.get("decay_per_hour", 0.0)) * mult
		var current: float = float(result[need_id])
		result[need_id] = NeedsMath.clamp_value(current - decay_per_hour * float(hours))
	return result

## Handler for EventBus.need_delta_requested: applies a one-shot delta to a
## single need (e.g. an action finishing) and emits change/critical signals.
func _on_need_delta_requested(need_id: String, amount: float) -> void:
	var new_values: Dictionary = NeedsMath.apply_delta(values, need_id, amount)
	_apply_new_values(new_values)

## Resets every need back to its data/rules/needs.json `start` value (MainMenu's
## New Game, Step 20). Does not emit need_changed/need_critical_changed (a
## fresh scene's HUD reads the reset values directly on its own _ready).
func reset() -> void:
	_load_defs()

## Restores need values from a save (SaveManager.load_slot, Step 19), casting
## every value to float (JSON turns ints into floats and back is a no-op) and
## reusing _apply_new_values so need_changed/need_critical_changed still fire
## for anything that moved or crossed.
func set_values(d: Dictionary) -> void:
	var casted: Dictionary = {}
	for need_id_variant in d.keys():
		casted[String(need_id_variant)] = float(d[need_id_variant])
	_apply_new_values(casted)

## Commits new_values over values, emitting need_changed for every changed need
## and need_critical_changed on any threshold crossing.
func _apply_new_values(new_values: Dictionary) -> void:
	var event_bus: Node = get_node("/root/EventBus")
	for need_id in new_values.keys():
		var new_value: float = float(new_values[need_id])
		var old_value: float = float(values.get(need_id, 0.0))
		values[need_id] = new_value
		if new_value != old_value:
			event_bus.need_changed.emit(need_id, new_value)
		var new_critical: bool = is_critical(need_id)
		if new_critical != _critical_state.get(need_id, false):
			_critical_state[need_id] = new_critical
			event_bus.need_critical_changed.emit(need_id, new_critical)
