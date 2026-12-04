class_name ActionListMenu
extends CanvasLayer
## Focus-navigable popup list of an interactable's actions. Opens on
## EventBus.action_list_requested, closes on "cancel" (consumed here so it does
## not also trigger "pause"), supports mouse hover/click and a hold-to-confirm
## bar for "risky" actions.

@export var tuning: InteractionTuning

@onready var _list: VBoxContainer = $Panel/VBoxContainer
@onready var _hold_bar: ProgressBar = $Panel/HoldBar

var _target: Interactable
var _holding_action: Dictionary = {}
var _hold_elapsed_s: float = 0.0

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/interaction_tuning.tres") as InteractionTuning
	visible = false
	_hold_bar.visible = false
	get_node("/root/EventBus").action_list_requested.connect(_on_action_list_requested)

func _process(delta: float) -> void:
	if _holding_action.is_empty():
		return
	if not Input.is_action_pressed("interact"):
		_cancel_hold()
		return
	_hold_elapsed_s += delta
	_hold_bar.value = InteractionMath.hold_progress(_hold_elapsed_s, tuning.hold_to_confirm_seconds) * 100.0
	if _hold_elapsed_s >= tuning.hold_to_confirm_seconds:
		_run_action(_holding_action)
		_cancel_hold()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("cancel"):
		_close()
		get_viewport().set_input_as_handled()

## Handler for EventBus.action_list_requested; builds one button per action and opens.
func _on_action_list_requested(target: Node) -> void:
	if not (target is Interactable):
		return
	_target = target as Interactable
	_rebuild_buttons()
	visible = true
	if _list.get_child_count() > 0:
		(_list.get_child(0) as Button).grab_focus()
	get_node("/root/EventBus").menu_opened.emit()

func _rebuild_buttons() -> void:
	for child in _list.get_children():
		child.queue_free()
	var actions: Array = _target.get_actions()
	var buttons: Array = []
	for action in actions:
		var action_dict: Dictionary = action
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.text = ObjectLoader.get_text(String(action_dict.get("label_key", action_dict.get("id", ""))))
		button.pressed.connect(_on_action_button_pressed.bind(action_dict))
		button.mouse_entered.connect(button.grab_focus)
		_list.add_child(button)
		buttons.append(button)
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)

func _on_action_button_pressed(action: Dictionary) -> void:
	if bool(action.get("risky", false)):
		_holding_action = action
		_hold_elapsed_s = 0.0
		_hold_bar.visible = true
		_hold_bar.value = 0.0
		return
	_run_action(action)
	_close()

func _cancel_hold() -> void:
	_holding_action = {}
	_hold_elapsed_s = 0.0
	_hold_bar.visible = false

func _run_action(action: Dictionary) -> void:
	var runner: Node = get_tree().get_first_node_in_group("action_runner")
	if runner != null:
		runner.call("start_action", _target, action)
	_close()

func _close() -> void:
	_cancel_hold()
	visible = false
	get_node("/root/EventBus").menu_closed.emit()
