class_name PerkChoicePopup
extends CanvasLayer
## Focus-navigable perk-choice popup. Fires on EventBus.perk_choice_available;
## blocks all world input until the player picks one perk. Calls
## GameState.add_perk(id) on choice and re-enables world input.

var _panel: Panel
var _title_label: Label
var _choices_box: HBoxContainer
var _was_paused: bool = false
var _pending_perk_ids: Array = []

func _ready() -> void:
	visible = false
	_build_panel()
	get_node("/root/EventBus").perk_choice_available.connect(_on_perk_choice_available)

## Builds the popup panel and buttons container programmatically.
func _build_panel() -> void:
	_panel = Panel.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -300.0
	_panel.offset_top = -150.0
	_panel.offset_right = 300.0
	_panel.offset_bottom = 150.0
	add_child(_panel)
	_title_label = Label.new()
	_title_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_label.offset_left = 16.0
	_title_label.offset_top = 12.0
	_title_label.offset_right = -16.0
	_title_label.offset_bottom = 36.0
	_panel.add_child(_title_label)
	_choices_box = HBoxContainer.new()
	_choices_box.set_anchors_preset(Control.PRESET_CENTER)
	_choices_box.offset_left = -260.0
	_choices_box.offset_top = 20.0
	_choices_box.offset_right = 260.0
	_choices_box.offset_bottom = 100.0
	_choices_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(_choices_box)

## Handler for EventBus.perk_choice_available: shows the popup with one button per perk.
func _on_perk_choice_available(_skill_id: String, _level: int, perk_ids: Array) -> void:
	_pending_perk_ids = perk_ids
	_title_label.text = ObjectLoader.get_text("perk.popup.title")
	for child in _choices_box.get_children():
		_choices_box.remove_child(child)
		child.free()
	var buttons: Array = []
	var registry: Node = get_node("/root/DataRegistry")
	for perk_id_variant in perk_ids:
		var perk_id: String = String(perk_id_variant)
		var perk_data: Dictionary = registry.get_entry("perks", perk_id)
		var perk_name: String = ObjectLoader.get_text(String(perk_data.get("name_key", perk_id)))
		var perk_desc: String = ObjectLoader.get_text(String(perk_data.get("desc_key", "")))
		var vbox: VBoxContainer = VBoxContainer.new()
		var name_label: Label = Label.new()
		name_label.text = perk_name
		var desc_label: Label = Label.new()
		desc_label.text = perk_desc
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var btn: Button = Button.new()
		btn.text = ObjectLoader.get_text("perk.popup.choose")
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(_choose.bind(perk_id))
		vbox.add_child(name_label)
		vbox.add_child(desc_label)
		vbox.add_child(btn)
		_choices_box.add_child(vbox)
		buttons.append(btn)
	# Wire focus neighbors for keyboard nav.
	for i in range(buttons.size()):
		var button: Button = buttons[i]
		var next_button: Button = buttons[(i + 1) % buttons.size()]
		var prev_button: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		button.focus_neighbor_right = button.get_path_to(next_button)
		button.focus_neighbor_left = button.get_path_to(prev_button)
	_lock_world()
	visible = true
	if buttons.size() > 0:
		(buttons[0] as Button).grab_focus()

## Adds the chosen perk to GameState and closes the popup.
func _choose(perk_id: String) -> void:
	get_node("/root/GameState").add_perk(perk_id)
	visible = false
	_unlock_world()

func _lock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", true)
	var game_clock: Node = get_node("/root/GameClock")
	_was_paused = bool(game_clock.get("paused"))
	game_clock.set("paused", true)

func _unlock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", false)
	get_node("/root/GameClock").set("paused", _was_paused)
