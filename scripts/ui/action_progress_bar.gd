class_name ActionProgressBar
extends CanvasLayer
## Shows a ProgressBar while a timed interactable action is running, driven by
## EventBus.action_started/action_progress/action_finished.

@onready var _bar: ProgressBar = $ProgressBar

func _ready() -> void:
	visible = false
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.action_started.connect(_on_action_started)
	event_bus.action_progress.connect(_on_action_progress)
	event_bus.action_finished.connect(_on_action_finished)

## Handler for EventBus.action_started; shows the bar at zero progress.
func _on_action_started(_object_id: String, _action_id: String, _duration_s: float) -> void:
	visible = true
	_bar.value = 0.0

## Handler for EventBus.action_progress; ratio is 0..1.
func _on_action_progress(ratio: float) -> void:
	_bar.value = ratio * 100.0

## Handler for EventBus.action_finished; hides the bar.
func _on_action_finished(_object_id: String, _action_id: String) -> void:
	visible = false
