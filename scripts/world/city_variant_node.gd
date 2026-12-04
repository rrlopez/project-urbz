class_name CityVariantNode
extends Node3D
## A scene-variant placeholder shown/hidden based on one CityVisuals
## world_state (systems/city-state.md `visual_thresholds`; step16-plan.md
## task 4). Holds no logic of its own beyond toggling `visible`.

## The world_state id (CityVisuals.is_active) this node is bound to.
@export var world_state: String = ""
## If true, visible while world_state is active; if false, visible while it
## is NOT active (for a node meant to show only in the "off" case).
@export var show_when_active: bool = true

func _ready() -> void:
	get_node("/root/EventBus").city_world_state_changed.connect(_on_city_world_state_changed)
	_refresh()

## Handler for EventBus.city_world_state_changed: refreshes visibility only
## when it's this node's own world_state that changed.
func _on_city_world_state_changed(changed_world_state: String, _active: bool) -> void:
	if changed_world_state == world_state:
		_refresh()

## Sets `visible` from CityVisuals.is_active(world_state) and show_when_active.
func _refresh() -> void:
	var is_active: bool = get_node("/root/CityVisuals").is_active(world_state)
	visible = is_active == show_when_active
