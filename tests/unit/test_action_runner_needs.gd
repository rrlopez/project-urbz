extends GutTest

var _player: PlayerController
var _runner: ActionRunner
var _target: Interactable

func before_each() -> void:
	_player = load("res://scenes/characters/player_placeholder.tscn").instantiate()
	add_child_autofree(_player)
	_runner = ActionRunner.new()
	_player.add_child(_runner)
	_target = load("res://scenes/interaction/interactable.tscn").instantiate()
	_target.object_id = "fridge"
	add_child_autofree(_target)
	_target._load_definition()

func test_finish_emits_need_delta_requested_per_entry() -> void:
	_runner._target = _target
	_runner._action = {"id": "eat", "needs": [{"need": "hunger", "amount": 30}]}
	watch_signals(get_node("/root/EventBus"))
	_runner._finish_action()
	assert_signal_emitted_with_parameters(get_node("/root/EventBus"), "need_delta_requested", ["hunger", 30.0])

func test_finish_emits_one_delta_per_needs_entry() -> void:
	_runner._target = _target
	_runner._action = {"id": "fetch_water", "needs": [
		{"need": "hygiene", "amount": 5},
		{"need_delta": {"need": "peace", "amount": 2}},
	]}
	watch_signals(get_node("/root/EventBus"))
	_runner._finish_action()
	assert_signal_emit_count(get_node("/root/EventBus"), "need_delta_requested", 2)

func test_cancel_emits_no_need_delta_requested() -> void:
	_runner._target = _target
	_runner._action = {"id": "eat", "needs": [{"need": "hunger", "amount": 30}]}
	_runner._busy = true
	watch_signals(get_node("/root/EventBus"))
	_runner._cancel()
	assert_signal_emit_count(get_node("/root/EventBus"), "need_delta_requested", 0)

func test_finish_grants_skill_xp_from_action() -> void:
	get_node("/root/GameState").reset()
	_runner._target = _target
	_runner._action = {"id": "cook", "skill_xp": {"cooking": 6}}
	watch_signals(get_node("/root/EventBus"))
	_runner._finish_action()
	assert_signal_emitted(get_node("/root/EventBus"), "skill_xp_gained")

func test_finish_no_skill_xp_field_emits_no_xp() -> void:
	get_node("/root/GameState").reset()
	_runner._target = _target
	_runner._action = {"id": "eat", "needs": [{"need": "hunger", "amount": 30}]}
	watch_signals(get_node("/root/EventBus"))
	_runner._finish_action()
	assert_signal_emit_count(get_node("/root/EventBus"), "skill_xp_gained", 0)
