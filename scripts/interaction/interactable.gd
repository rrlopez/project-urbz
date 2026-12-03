class_name Interactable
extends Area3D
## Data holder for one placed interactable object: loads its JSON definition by
## object_id and toggles a highlight outline mesh. No action logic here.

## data/objects/<object_id>.json id; must match the "id" field in that file.
@export var object_id: String = ""
## Optional child mesh shown only while this object is the detected target.
@export var outline_path: NodePath

## Parsed object definition (id, name_key, actions[]), empty if loading failed.
var definition: Dictionary = {}

var _outline: Node3D

func _ready() -> void:
	add_to_group("interactable")
	if not outline_path.is_empty():
		_outline = get_node(outline_path) as Node3D
	if _outline != null:
		_outline.visible = false
	_load_definition()

## (Re)loads definition from data/objects/<object_id>.json via ObjectLoader.
func _load_definition() -> void:
	if object_id.is_empty():
		push_error("Interactable %s has no object_id set" % name)
		return
	var result: Dictionary = ObjectLoader.load_object(object_id)
	if not result.ok:
		push_error("Interactable %s failed to load '%s': %s" % [name, object_id, result.errors])
		return
	definition = result.data

## Shows or hides this object's highlight outline (called by InteractionDetector).
func set_highlighted(highlighted: bool) -> void:
	if _outline != null:
		_outline.visible = highlighted

## Returns the localized display name for this object (obj.* key via ObjectLoader).
func get_display_name() -> String:
	return ObjectLoader.get_text(String(definition.get("name_key", object_id)))

## Returns this object's actions array (empty if not loaded).
func get_actions() -> Array:
	var actions: Variant = definition.get("actions", [])
	if actions is Array:
		return actions
	return []
