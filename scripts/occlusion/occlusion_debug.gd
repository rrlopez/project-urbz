class_name OcclusionDebug
extends Node3D
## Dev-only overlay (only instantiated when OS.is_debug_build() is true,
## same convention as InputDebugOverlay/DebugPanel): draws this frame's
## occlusion rays as lines and lists each currently-faded building's id and
## ref count. Toggled by the occlusion_debug_toggle action (F3 - F1/F2 are
## already taken by the clock debug panel/input debug overlay).

@export var manager_path: NodePath

var _manager: OcclusionManager
var _mesh_instance: MeshInstance3D
var _immediate_mesh: ImmediateMesh
var _label: Label3D

func _ready() -> void:
	visible = false
	if not manager_path.is_empty():
		_manager = get_node(manager_path) as OcclusionManager
	_immediate_mesh = ImmediateMesh.new()
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _immediate_mesh
	var line_material: StandardMaterial3D = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.vertex_color_use_as_albedo = true
	line_material.no_depth_test = true
	_mesh_instance.material_override = line_material
	add_child(_mesh_instance)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.01
	_label.position = Vector3(0.0, 4.0, 0.0)
	add_child(_label)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("occlusion_debug_toggle"):
		visible = not visible

func _process(_delta: float) -> void:
	if not visible or _manager == null:
		return
	_redraw_rays()
	_refresh_label()

## Rebuilds the ray-line mesh from OcclusionManager.debug_last_rays.
func _redraw_rays() -> void:
	_immediate_mesh.clear_surfaces()
	var rays: Array = _manager.debug_last_rays
	if rays.is_empty():
		return
	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for ray_variant in rays:
		var ray: Dictionary = ray_variant
		_immediate_mesh.surface_set_color(Color(1.0, 0.2, 0.2))
		_immediate_mesh.surface_add_vertex(ray.get("from", Vector3.ZERO))
		_immediate_mesh.surface_set_color(Color(1.0, 0.2, 0.2))
		_immediate_mesh.surface_add_vertex(ray.get("to", Vector3.ZERO))
	_immediate_mesh.surface_end()

## Rebuilds the "building_id: count" list from OcclusionManager.debug_last_counts.
func _refresh_label() -> void:
	var lines: PackedStringArray = []
	lines.append("Faded buildings:")
	var counts: Dictionary = _manager.debug_last_counts
	for building_id in counts:
		lines.append("  %s: %d" % [building_id, counts[building_id]])
	_label.text = "\n".join(lines)
