class_name InteractionDetector
extends Area3D
## Child of the player. Each physics frame, finds the nearest in-range, in-view
## interactable (via InteractionMath) and emits EventBus.interact_target_changed.
## On "interact" press, runs the target's default action directly (single-action
## objects) or emits EventBus.action_list_requested (2+ actions), per D2.

## Path to the PlayerController this detector belongs to (default: parent).
@export var player_path: NodePath = NodePath("..")
@export var tuning: InteractionTuning

var _player: CharacterBody3D
var _current_target: Node = null
var _last_facing: Vector3 = Vector3(0, 0, -1)

func _ready() -> void:
	_player = get_node(player_path) as CharacterBody3D
	if tuning == null:
		tuning = load("res://resources/interaction_tuning.tres") as InteractionTuning
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = tuning.detection_radius
	shape.shape = sphere
	add_child(shape)
	collision_layer = 0
	collision_mask = 2
	monitoring = true

func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_update_facing()
	var areas: Array = get_overlapping_areas()
	var candidates: Array = []
	var nodes: Array = []
	for area in areas:
		if area is Interactable or area.is_in_group("interactable_npc"):
			candidates.append((area as Node3D).global_position)
			nodes.append(area)
	var index: int = InteractionMath.pick_nearest(
		_player.global_position, _last_facing, candidates, tuning.detection_radius, tuning.detection_fov_deg
	)
	var new_target: Node = nodes[index] if index >= 0 else null
	_set_target(new_target)

func _unhandled_input(event: InputEvent) -> void:
	if _current_target == null:
		return
	if get_node("/root/DialogueRunner").is_open:
		return
	if event.is_action_pressed("interact"):
		_on_interact_pressed()

## Updates the last-known facing direction from the player's horizontal velocity
## (the placeholder capsule does not rotate; see docs/wiki/open-questions.md D10).
func _update_facing() -> void:
	var horizontal: Vector3 = Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	if horizontal.length() > 0.01:
		_last_facing = horizontal.normalized()

## Updates _current_target, toggling highlight and emitting EventBus.interact_target_changed
## only when the target actually changes.
func _set_target(new_target: Node) -> void:
	if new_target == _current_target:
		return
	if _current_target is Interactable:
		(_current_target as Interactable).set_highlighted(false)
	_current_target = new_target
	if _current_target is Interactable:
		(_current_target as Interactable).set_highlighted(true)
	get_node("/root/EventBus").interact_target_changed.emit(_current_target)

## Starts the target's default action directly when it has exactly one action,
## otherwise asks the action list menu to open via EventBus; for an NPC's
## TalkArea (group "interactable_npc"), emits EventBus.npc_talk_requested instead.
func _on_interact_pressed() -> void:
	if _current_target.is_in_group("interactable_npc"):
		get_node("/root/EventBus").npc_talk_requested.emit(String(_current_target.get("npc_id")))
		return
	if not (_current_target is Interactable):
		return
	var interactable: Interactable = _current_target as Interactable
	var actions: Array = interactable.get_actions()
	if actions.size() == 1:
		var runner: Node = get_tree().get_first_node_in_group("action_runner")
		if runner != null:
			runner.call("start_action", interactable, actions[0])
		return
	get_node("/root/EventBus").action_list_requested.emit(interactable)
