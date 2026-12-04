class_name CityVisualsAutoload
extends Node
## Autoload. Computes which `world_state`s from data/city_state/city_state.json's
## `visual_thresholds` are currently active (systems/city-state.md), and emits
## EventBus.city_world_state_changed on transitions only. Holds no scene refs
## — CityVariantNode queries `is_active`/listens to the signal to toggle its
## own visibility.

## world_state id -> whether it is currently active.
var _active_states: Dictionary = {}

func _ready() -> void:
	get_node("/root/EventBus").city_var_changed.connect(_on_city_var_changed)
	recompute()

## Handler for EventBus.city_var_changed: any city variable change may flip a threshold.
func _on_city_var_changed(_var_id: String, _value: float) -> void:
	recompute()

## Re-evaluates every visual_thresholds entry against the current city
## variables and emits EventBus.city_world_state_changed for each world_state
## whose active/inactive status changed since the last call.
func recompute() -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("city_state", "city_state")
	var thresholds: Array = data.get("visual_thresholds", [])
	var state: Node = get_node("/root/GameState")
	var new_active: Dictionary = evaluate_thresholds(state.city, thresholds)
	var old_active: Dictionary = _active_states
	_active_states = new_active
	var event_bus: Node = get_node("/root/EventBus")
	for world_state in new_active.keys():
		var was_active: bool = bool(old_active.get(world_state, false))
		var is_active_now: bool = bool(new_active[world_state])
		if was_active != is_active_now:
			event_bus.city_world_state_changed.emit(String(world_state), is_active_now)

## Returns whether world_state is currently active.
func is_active(world_state: String) -> bool:
	return bool(_active_states.get(world_state, false))

## Returns every world_state currently active.
func active_world_states() -> Array[String]:
	var result: Array[String] = []
	for world_state in _active_states.keys():
		if _active_states[world_state]:
			result.append(String(world_state))
	return result

## Pure helper (unit-testable without autoloads): evaluates thresholds (each
## {var, gte|lte, world_state}) against city (var id -> value), returning
## world_state -> bool. A world_state is active if ANY entry naming it
## evaluates true (OR across entries); gte/lte bounds are inclusive.
static func evaluate_thresholds(city: Dictionary, thresholds: Array) -> Dictionary:
	var result: Dictionary = {}
	for threshold_variant in thresholds:
		var threshold: Dictionary = threshold_variant
		var world_state: String = String(threshold.get("world_state", ""))
		if world_state.is_empty():
			continue
		var var_id: String = String(threshold.get("var", ""))
		var value: float = float(city.get(var_id, 0.0))
		var met: bool = false
		if threshold.has("gte"):
			met = value >= float(threshold["gte"])
		elif threshold.has("lte"):
			met = value <= float(threshold["lte"])
		result[world_state] = bool(result.get(world_state, false)) or met
	return result
