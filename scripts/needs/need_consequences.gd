class_name NeedConsequences
extends Node
## Child of the player. Listens for EventBus.need_critical_changed and applies
## the one implemented gameplay consequence (D3): energy critical -> walk/run
## speed multiplier from NeedsTuning; recovers to 1.0 otherwise. Other needs'
## critical state is visual-only and not handled here.

@export var player_path: NodePath = NodePath("..")
@export var tuning: NeedsTuning

var _player: PlayerController

func _ready() -> void:
	_player = get_node(player_path) as PlayerController
	if tuning == null:
		tuning = load("res://resources/needs_tuning.tres") as NeedsTuning
	get_node("/root/EventBus").need_critical_changed.connect(_on_need_critical_changed)

## Handler for EventBus.need_critical_changed; only "energy" drives a consequence.
func _on_need_critical_changed(need_id: String, is_critical: bool) -> void:
	if need_id != "energy":
		return
	_player.speed_multiplier = tuning.energy_critical_speed_multiplier if is_critical else 1.0
