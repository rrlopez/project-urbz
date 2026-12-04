class_name CityStatusHud
extends CanvasLayer
## Top-right HUD (below ReputationHud): six Labels showing the six city
## variables, updated via EventBus.city_var_changed. Display only, not
## focusable (systems/city-state.md "a city status panel shows all six
## variables"; step16-plan.md task 5).

## The six city variable ids, in display order (data_templates.md section 12).
const CITY_VAR_IDS: PackedStringArray = [
	"housing_security", "flood_readiness", "corruption_level",
	"community_cohesion", "economic_health", "information_climate",
]

@onready var _vbox: VBoxContainer = $Panel/VBox

func _ready() -> void:
	var state: Node = get_node("/root/GameState")
	for var_id in CITY_VAR_IDS:
		_update_label(var_id, state.get_city(var_id))
	get_node("/root/EventBus").city_var_changed.connect(_update_label)

## Handler for EventBus.city_var_changed: refreshes var_id's Label text.
func _update_label(var_id: String, value: float) -> void:
	if not CITY_VAR_IDS.has(var_id):
		return
	var label: Label = _vbox.get_node(_label_node_name(var_id)) as Label
	if label == null:
		return
	var display_name: String = ObjectLoader.get_text("city_var_%s" % var_id)
	label.text = "%s: %d" % [display_name, int(round(value))]

## Returns the scene node name for var_id's Label (PascalCase + "Label").
func _label_node_name(var_id: String) -> String:
	return "%sLabel" % var_id.capitalize().replace(" ", "")
