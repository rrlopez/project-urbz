class_name BarkDirectorAutoload
extends Node
## Autoload (registered as "BarkDirector", after NpcDirector in project.godot
## [autoload]). On every EventBus.minute_changed, picks at most one ambient
## bark per spawned NPC in NpcDirector's active district (BarkLogic, pure,
## injected matcher/roll) and emits EventBus.npc_bark; cooldowns are tracked
## in game minutes (GameClock.total_minutes) so they follow the game clock,
## not real time. No direct NpcCharacter references — NpcDirector owns those
## and listens for npc_bark itself.

## npc_id -> ("<bark index>" -> last-fired game minute), per BarkLogic.pick_bark.
var _last_fired: Dictionary = {}

func _ready() -> void:
	get_node("/root/EventBus").minute_changed.connect(_on_minute_changed)

## Handler for EventBus.minute_changed: tries one bark pick per NPC currently
## spawned in NpcDirector's active district.
func _on_minute_changed(_total_minutes: int) -> void:
	var npc_director: Node = get_node("/root/NpcDirector")
	var data_registry: Node = get_node("/root/DataRegistry")
	var game_clock: Node = get_node("/root/GameClock")
	var active_district: String = String(npc_director.get("active_district"))
	var now_min: int = int(game_clock.get("total_minutes"))
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	for npc_id_variant in data_registry.get_ids("npcs"):
		var npc_id: String = String(npc_id_variant)
		if String(npc_director.call("npc_district", npc_id)) != active_district:
			continue
		_try_bark(npc_id, matcher, now_min)

## Picks and fires one bark for npc_id, if its barks data has a ready, matching entry.
func _try_bark(npc_id: String, matcher: Callable, now_min: int) -> void:
	var data_registry: Node = get_node("/root/DataRegistry")
	if not data_registry.has_entry("barks", npc_id):
		return
	var data: Dictionary = data_registry.get_entry("barks", npc_id)
	var barks: Array = data.get("barks", [])
	var last_fired: Dictionary = _last_fired.get(npc_id, {})
	var roll: float = get_node("/root/GameState").next_roll()
	var picked: Dictionary = BarkLogic.pick_bark(barks, matcher, last_fired, now_min, roll)
	if picked.is_empty():
		return
	last_fired[str(picked["index"])] = now_min
	_last_fired[npc_id] = last_fired
	get_node("/root/EventBus").npc_bark.emit(npc_id, String(picked["line_key"]))
