class_name ActionRunner
extends Node
## Child of the player. Runs one interactable action: optional auto-walk to the
## target, locks player input, times the action (duration_min scaled by
## InteractionTuning.seconds_per_game_minute, capped at max_action_seconds),
## emits progress, applies the action's needs[] deltas via EventBus on finish
## (not on cancel), prints the still-not-yet-implemented effects, then unlocks.

@export var player_path: NodePath = NodePath("..")
@export var tuning: InteractionTuning

var _player: PlayerController
var _busy: bool = false
var _target: Interactable
var _action: Dictionary = {}
var _elapsed_s: float = 0.0
var _duration_s: float = 0.0
var _auto_walking: bool = false

func _ready() -> void:
	add_to_group("action_runner")
	_player = get_node(player_path) as PlayerController
	if tuning == null:
		tuning = load("res://resources/interaction_tuning.tres") as InteractionTuning

## Starts action on target; ignored if an action is already running. Auto-walks
## the player to the target first when it is farther than auto_walk_threshold.
func start_action(target: Interactable, action: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	_target = target
	_action = action
	_elapsed_s = 0.0
	var duration_min: float = float(action.get("duration_min", 0.0))
	_duration_s = minf(duration_min * tuning.seconds_per_game_minute, tuning.max_action_seconds)
	_player.input_locked = true
	var distance: float = _player.global_position.distance_to(_target.global_position)
	_auto_walking = InteractionMath.is_far(distance, tuning.auto_walk_threshold)
	set_physics_process(true)
	if not _auto_walking:
		_begin_timed_action()

func _physics_process(delta: float) -> void:
	if not _busy:
		set_physics_process(false)
		return
	if _auto_walking:
		var arrived: bool = _player.move_toward_point(_target.global_position, tuning.auto_walk_stop_distance, delta)
		if Input.is_action_just_pressed("cancel") or Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
			_cancel()
			return
		if arrived:
			_auto_walking = false
			_begin_timed_action()
		return
	_elapsed_s += delta
	var ratio: float = clampf(_elapsed_s / _duration_s, 0.0, 1.0) if _duration_s > 0.0 else 1.0
	get_node("/root/EventBus").action_progress.emit(ratio)
	if _elapsed_s >= _duration_s:
		_finish_action()

## Aborts the in-progress auto-walk/action and unlocks the player without finishing.
func _cancel() -> void:
	_busy = false
	_auto_walking = false
	_player.input_locked = false
	set_physics_process(false)

func _begin_timed_action() -> void:
	get_node("/root/EventBus").action_started.emit(_target.object_id, String(_action.get("id", "")), _duration_s)

func _finish_action() -> void:
	_apply_needs()
	_apply_skill_xp()
	_print_effect()
	get_node("/root/EventBus").action_finished.emit(_target.object_id, String(_action.get("id", "")))
	_busy = false
	_player.input_locked = false
	set_physics_process(false)

## Emits EventBus.need_delta_requested for each entry in the action's needs[]
## array (D8: applied once on finish; a cancelled action never reaches here).
func _apply_needs() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	for entry_variant in _action.get("needs", []):
		var delta: Dictionary = NeedsMath.effect_to_delta(entry_variant)
		if delta.is_empty():
			continue
		event_bus.need_delta_requested.emit(String(delta["need"]), float(delta["amount"]))

## Calls GameState.add_skill_xp for each entry in the action's skill_xp dict
## (data_templates.md section 11; e.g. {"cooking": 6}). No-op if absent.
func _apply_skill_xp() -> void:
	var xp_map: Variant = _action.get("skill_xp")
	if not (xp_map is Dictionary):
		return
	var state: Node = get_node("/root/GameState")
	for skill_id_variant in (xp_map as Dictionary).keys():
		var skill_id: String = String(skill_id_variant)
		var amount: float = float((xp_map as Dictionary)[skill_id_variant])
		state.add_skill_xp(skill_id, amount)

## Console-print placeholder for the action's not-yet-implemented effects
## (requires/social_chance/may_give; see docs/wiki/open-questions.md D9).
func _print_effect() -> void:
	print("[effect] %s.%s needs=%s requires=%s social_chance=%s may_give=%s" % [
		_target.object_id,
		String(_action.get("id", "")),
		_action.get("needs", []),
		_action.get("requires", {}),
		_action.get("social_chance", null),
		_action.get("may_give", []),
	])
