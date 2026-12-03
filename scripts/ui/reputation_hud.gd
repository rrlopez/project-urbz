class_name ReputationHud
extends CanvasLayer
## Top-right HUD: two Labels showing Community Trust and Influence, updated via
## EventBus.trust_changed/influence_changed. Display only, not focusable.

@onready var _trust_label: Label = $Panel/VBox/TrustLabel
@onready var _influence_label: Label = $Panel/VBox/InfluenceLabel

func _ready() -> void:
	var state: Node = get_node("/root/GameState")
	_update_trust(state.trust)
	_update_influence(state.influence)
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.trust_changed.connect(_update_trust)
	event_bus.influence_changed.connect(_update_influence)

## Handler for EventBus.trust_changed: refreshes the Trust label.
func _update_trust(value: int) -> void:
	_trust_label.text = ObjectLoader.get_text("hud.trust") % value

## Handler for EventBus.influence_changed: refreshes the Influence label.
func _update_influence(value: int) -> void:
	_influence_label.text = ObjectLoader.get_text("hud.influence") % value
