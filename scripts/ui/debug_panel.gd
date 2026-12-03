class_name DebugPanel
extends CanvasLayer
## Dev-only panel (only instantiated when OS.is_debug_build() is true) for jumping the
## clock and forcing day types. Toggled by the debug_panel_toggle action (F1), distinct
## from Step 2's debug_toggle (F2) input-device overlay. Focus-navigable.

@onready var _buttons: VBoxContainer = $Panel/VBox

## Current state of the NPC activity Label3D toggle (hidden by default, npc-schedules.md).
var _npc_activity_visible: bool = false

func _ready() -> void:
	visible = false
	_wire_button("JumpHourButton", "debug.jump_hour", _on_jump_hour_pressed)
	_wire_button("JumpDayButton", "debug.jump_day", _on_jump_day_pressed)
	_wire_button("ForceWeekdayButton", "debug.force_weekday", _on_force_weekday_pressed)
	_wire_button("ForceWeekendButton", "debug.force_weekend", _on_force_weekend_pressed)
	_wire_button("ForcePaydayButton", "debug.force_payday", _on_force_payday_pressed)
	_wire_button("ClearForceButton", "debug.clear_force", _on_clear_force_pressed)
	_wire_button("ToggleNpcActivityButton", "debug.toggle_npc_activity", _on_toggle_npc_activity_pressed)
	_add_teleport_buttons()
	_chain_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_panel_toggle"):
		visible = not visible
		if visible:
			(_buttons.get_child(0) as Button).grab_focus()

func _wire_button(node_name: String, text_key: String, handler: Callable) -> void:
	var button: Button = _buttons.get_node(node_name) as Button
	button.text = ObjectLoader.get_text(text_key)
	button.pressed.connect(handler)

## Appends one teleport button per LocationService.get_location_ids() entry;
## pressing it emits EventBus.debug_teleport_requested(location_id) (Step 8).
func _add_teleport_buttons() -> void:
	var location_service: Node = get_node("/root/LocationService")
	var data_registry: Node = get_node("/root/DataRegistry")
	var prefix: String = ObjectLoader.get_text("debug.teleport_prefix")
	for location_id in location_service.get_location_ids():
		var data: Dictionary = data_registry.get_entry("locations", String(location_id))
		var display_name: String = ObjectLoader.get_text(String(data.get("name_key", location_id)))
		var button: Button = Button.new()
		button.name = "Teleport_%s_Button" % String(location_id)
		button.focus_mode = Control.FOCUS_ALL
		button.text = prefix % display_name
		button.pressed.connect(_on_teleport_pressed.bind(String(location_id)))
		_buttons.add_child(button)

func _on_teleport_pressed(location_id: String) -> void:
	get_node("/root/EventBus").debug_teleport_requested.emit(location_id)

## Chains Up/Down focus between the panel's buttons in order, wrapping top-to-bottom.
func _chain_focus() -> void:
	var buttons: Array = _buttons.get_children()
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_bottom = button.get_path_to(next_button)
		button.focus_neighbor_top = button.get_path_to(prev_button)

func _on_jump_hour_pressed() -> void:
	get_node("/root/GameClock").jump_hours(1)

func _on_jump_day_pressed() -> void:
	get_node("/root/GameClock").jump_days(1)

func _on_force_weekday_pressed() -> void:
	get_node("/root/GameClock").force_day_type("weekday")

func _on_force_weekend_pressed() -> void:
	get_node("/root/GameClock").force_day_type("weekend")

func _on_force_payday_pressed() -> void:
	get_node("/root/GameClock").force_day_type("payday")

func _on_clear_force_pressed() -> void:
	get_node("/root/GameClock").force_day_type("")

## Toggles the NPC activity Label3D visibility (Step 9 debug requirement) via EventBus.
func _on_toggle_npc_activity_pressed() -> void:
	_npc_activity_visible = not _npc_activity_visible
	get_node("/root/EventBus").debug_npc_activity_toggled.emit(_npc_activity_visible)
