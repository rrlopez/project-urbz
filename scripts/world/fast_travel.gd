class_name FastTravelAutoload
extends Node
## Autoload (registered after GameState/EffectRunner in project.godot
## [autoload]). Lets the player travel directly between a service's `stops`
## (data_templates.md section 3.1 `services[]`) once that service id has been
## unlocked (GameState.unlocked_services, via the `unlock_service` effect).
## Travel is free (Decision, docs/wiki/plans/step-17.md: no pesos cost gating
## yet, no economy system exists). Reuses LocationService's anchor teleport
## the same way DebugPanel's teleport buttons do: this autoload only emits
## EventBus.fast_travel_requested(stop_id); a district script (e.g.
## scripts/districts/tabing_ilog_test.gd) does the actual player move.

## Default service id for Step 17's single fast-travel service (Manong Ben's
## `jeepney_fast_travel`, data/npcs/jeepney_barker_manong_ben.json).
const DEFAULT_SERVICE_ID: String = "jeepney_fast_travel"

## Prefix a dialogue choice's `choice_id` must use to request fast travel
## (e.g. "travel:tricycle_terminal"), reusing the same choice_id dispatch
## DialogueRunner already emits (EventBus.quest_choice_made) for quest
## choices, so the stop-list menu is just a normal focus-navigable dialogue
## choices[] array (data_templates.md section 7) with no new UI.
const CHOICE_PREFIX: String = "travel:"

func _ready() -> void:
	get_node("/root/EventBus").quest_choice_made.connect(_on_choice_made)

## Handler for EventBus.quest_choice_made: if choice_id starts with
## CHOICE_PREFIX, travels to the stop id after it (DEFAULT_SERVICE_ID).
## Ignores any other choice_id (quest/side-quest choices).
func _on_choice_made(choice_id: String) -> void:
	if not choice_id.begins_with(CHOICE_PREFIX):
		return
	travel(choice_id.substr(CHOICE_PREFIX.length()))

## Returns the data/npcs `services[]` entry with this id (from whichever NPC
## declares it), or {} if no loaded NPC offers that service.
func get_service(service_id: String) -> Dictionary:
	var registry: Node = get_node("/root/DataRegistry")
	for npc_id_variant in registry.get_ids("npcs"):
		var npc_data: Dictionary = registry.get_entry("npcs", String(npc_id_variant))
		for service_variant in npc_data.get("services", []):
			var service: Dictionary = service_variant
			if String(service.get("id", "")) == service_id:
				return service
	return {}

## Returns whether the player can currently travel to stop_id via service_id:
## the service must be unlocked (GameState.unlocked_services) and stop_id must
## be one of its declared `stops`.
func can_travel(service_id: String, stop_id: String) -> bool:
	if not get_node("/root/GameState").is_service_unlocked(service_id):
		return false
	var service: Dictionary = get_service(service_id)
	return (service.get("stops", []) as Array).has(stop_id)

## Travels to stop_id via service_id (default DEFAULT_SERVICE_ID): emits
## EventBus.fast_travel_requested(stop_id) for a district script to handle the
## actual teleport. No-op (push_warning) if can_travel is false.
func travel(stop_id: String, service_id: String = DEFAULT_SERVICE_ID) -> void:
	if not can_travel(service_id, stop_id):
		push_warning("[FastTravel] travel: '%s' is not a reachable stop for service '%s'" % [stop_id, service_id])
		return
	get_node("/root/EventBus").fast_travel_requested.emit(stop_id)
