class_name TutorialDirector
extends Node
## Node in the gameplay district scene (Step 20 Ordered task 7). Walks
## data/tutorial/tutorial_steps.json in order (TutorialLogic.next_step),
## showing one TutorialPrompt at a time and advancing when that step's
## `complete_on` fires: `{"input": true}` steps complete on any movement
## input; `{"event": "<signal>"}` steps complete the first time that
## EventBus signal fires at all (any arity, same generic-dispatch pattern as
## EventLogAutoload — docs/reference/godot-api-notes.md 2026-12-04). Already-
## completed steps (GameState.completed_tutorial_steps) are skipped, so a
## reload/Continue never re-shows a finished prompt.

const TutorialPromptScene: PackedScene = preload("res://scenes/ui/tutorial_prompt.tscn")
const MOVE_ACTIONS: PackedStringArray = ["move_up", "move_down", "move_left", "move_right"]

var _steps: Array = []
var _current_step: Dictionary = {}
var _prompt: Node = null

func _ready() -> void:
	_steps = (get_node("/root/DataRegistry").get_entry("tutorial", "tutorial_steps").get("steps", []) as Array)
	_prompt = TutorialPromptScene.instantiate()
	add_child(_prompt)
	_connect_event_signals()
	get_node("/root/EventBus").game_loaded.connect(_on_game_loaded)
	_advance()

func _unhandled_input(event: InputEvent) -> void:
	if _current_step.is_empty():
		return
	var complete_on: Dictionary = _current_step.get("complete_on", {})
	if not bool(complete_on.get("input", false)):
		return
	for action in MOVE_ACTIONS:
		if event.is_action_pressed(action):
			_complete_current()
			return

## Connects one generic, arity-matched handler per step whose `complete_on`
## names an EventBus signal, bound with that step's id.
func _connect_event_signals() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	for step_variant in _steps:
		var step: Dictionary = step_variant
		var complete_on: Dictionary = step.get("complete_on", {})
		var signal_name: String = String(complete_on.get("event", ""))
		if signal_name.is_empty() or not event_bus.has_signal(signal_name):
			continue
		var handler: Callable = _handler_for_arity(_signal_arity(event_bus, signal_name))
		if handler.is_valid():
			event_bus.connect(signal_name, handler.bind(String(step.get("id", ""))))

func _signal_arity(obj: Object, signal_name: String) -> int:
	for info_variant in obj.get_signal_list():
		var info: Dictionary = info_variant
		if String(info.get("name", "")) == signal_name:
			return (info.get("args", []) as Array).size()
	return -1

func _handler_for_arity(n: int) -> Callable:
	match n:
		0:
			return Callable(self, "_on_event_0")
		1:
			return Callable(self, "_on_event_1")
		2:
			return Callable(self, "_on_event_2")
		3:
			return Callable(self, "_on_event_3")
		4:
			return Callable(self, "_on_event_4")
		_:
			return Callable()

func _on_event_0(step_id: String) -> void:
	_on_step_event(step_id)

func _on_event_1(_a: Variant, step_id: String) -> void:
	_on_step_event(step_id)

func _on_event_2(_a: Variant, _b: Variant, step_id: String) -> void:
	_on_step_event(step_id)

func _on_event_3(_a: Variant, _b: Variant, _c: Variant, step_id: String) -> void:
	_on_step_event(step_id)

func _on_event_4(_a: Variant, _b: Variant, _c: Variant, _d: Variant, step_id: String) -> void:
	_on_step_event(step_id)

## Completes step_id only if it is the currently-shown step (ignores events
## for steps that already finished or haven't started yet).
func _on_step_event(step_id: String) -> void:
	if not _current_step.is_empty() and String(_current_step.get("id", "")) == step_id:
		_complete_current()

func _complete_current() -> void:
	var id: String = String(_current_step.get("id", ""))
	get_node("/root/GameState").complete_tutorial_step(id)
	get_node("/root/EventBus").tutorial_step_completed.emit(id)
	_advance()

## Re-resolves the current step after a save load (completed_tutorial_steps
## may have changed).
func _on_game_loaded(_slot: int) -> void:
	_advance()

## Resolves and shows the next not-yet-completed step, or hides the prompt
## once every step is done.
func _advance() -> void:
	var completed: Array = get_node("/root/GameState").completed_tutorial_steps
	_current_step = TutorialLogic.next_step(_steps, completed)
	if _current_step.is_empty():
		_prompt.call("hide_step")
		return
	var id: String = String(_current_step.get("id", ""))
	_prompt.call("show_step", ObjectLoader.get_text(String(_current_step.get("text_key", ""))), String(_current_step.get("glyph_action", "")))
	get_node("/root/EventBus").tutorial_step_shown.emit(id)
