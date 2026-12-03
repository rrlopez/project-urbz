extends Node
## Autoload (after DataRegistry/EventBus in project.godot). Resolves a
## (location_id, anchor_name) pair — declared in data/locations/<district>.json
## (data_templates.md section 9) and placed in a district scene as LocationArea/
## Marker3D nodes — to a navmesh-snapped world position. Callers must ensure the
## district's navmesh has finished its first sync before calling
## get_anchor_position (locations-anchors.md risk: the nav map is empty for a
## few frames after a runtime bake).

## location_id (String) -> Dictionary{anchor_name (String) -> Marker3D}, built by register_areas().
var _markers: Dictionary = {}

## Scans root's descendants for LocationArea nodes and records their Marker3D
## anchor children (keyed by node name), replacing any previously registered
## areas. Logs a warning (never blocks) when an area's location_id has no
## data/locations entry, or a data anchor has no matching Marker3D child.
func register_areas(root: Node) -> void:
	_markers.clear()
	_collect_areas(root)

## Returns whether location_id has a data/locations entry with a non-empty anchors list.
func has_location(location_id: String) -> bool:
	var data_registry: Node = get_node("/root/DataRegistry")
	var data: Dictionary = data_registry.get_entry("locations", location_id)
	return data.get("anchors") is Array and not (data["anchors"] as Array).is_empty()

## Returns the anchor names declared in data/locations for location_id (empty if unknown).
func get_anchor_names(location_id: String) -> PackedStringArray:
	var data_registry: Node = get_node("/root/DataRegistry")
	var data: Dictionary = data_registry.get_entry("locations", location_id)
	var result: PackedStringArray = PackedStringArray()
	var anchors: Variant = data.get("anchors")
	if anchors is Array:
		for anchor_variant in (anchors as Array):
			result.append(String(anchor_variant))
	return result

## Returns every data/locations id that has a non-empty anchors list (skips the
## district-file wrapper entry, which has no "anchors" field of its own).
func get_location_ids() -> PackedStringArray:
	var data_registry: Node = get_node("/root/DataRegistry")
	var result: PackedStringArray = PackedStringArray()
	for location_id in data_registry.get_ids("locations"):
		if has_location(String(location_id)):
			result.append(String(location_id))
	return result

## Resolves location_id + anchor (first data anchor when empty) to a world
## position snapped to the registering LocationArea's navigation map. Returns
## Vector3.INF and logs a push_warning for an unknown location id, an unknown
## anchor name, or an anchor with no registered Marker3D.
func get_anchor_position(location_id: String, anchor: String = "") -> Vector3:
	if not has_location(location_id):
		push_warning("LocationService: unknown location id '%s'" % location_id)
		return Vector3.INF
	var anchor_name: String = anchor
	if anchor_name.is_empty():
		anchor_name = get_anchor_names(location_id)[0]
	var markers: Dictionary = _markers.get(location_id, {})
	if not markers.has(anchor_name):
		push_warning("LocationService: location '%s' has no registered anchor '%s'" % [location_id, anchor_name])
		return Vector3.INF
	var marker: Marker3D = markers[anchor_name]
	var map_rid: RID = marker.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(map_rid, marker.global_position)

## Recursively walks node and its children, registering every LocationArea found.
func _collect_areas(node: Node) -> void:
	if node is LocationArea:
		_register_one_area(node as LocationArea)
	for child in node.get_children():
		_collect_areas(child)

## Records one LocationArea's Marker3D children under its location_id, warning
## (not erroring) on a missing data entry or a data anchor without a matching marker.
func _register_one_area(area: LocationArea) -> void:
	var location_id: String = area.location_id
	var anchors: Dictionary = {}
	for child in area.get_children():
		if child is Marker3D:
			anchors[String(child.name)] = child
	_markers[location_id] = anchors
	var data_registry: Node = get_node("/root/DataRegistry")
	if not data_registry.has_entry("locations", location_id):
		push_warning("LocationService: registered area id '%s' has no matching data/locations entry" % location_id)
		return
	for anchor_name in get_anchor_names(location_id):
		if not anchors.has(anchor_name):
			push_warning("LocationService: location '%s' data anchor '%s' has no matching Marker3D" % [location_id, anchor_name])
