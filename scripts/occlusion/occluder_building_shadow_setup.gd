class_name OccluderBuildingShadowSetup
## Static helper for the `occluder_building` convention (docs/wiki/systems/
## occlusion.md): gives a building's discard-faded `MeshInstance3D` a second,
## shadow-only sibling mesh so the building's own cast shadow stays full
## strength no matter how faded it is (Step 21A playtest bug fix, 2026-12-04 -
## `occluder_building.gdshader`'s dithered `discard` also discarded fragments
## in the shadow-map pass, so a faded building's shadow faded with it).
## District scripts call `setup(building_node)` once per `occluder_building`-
## group node at `_ready`, alongside their existing per-building color setup
## (e.g. `tabing_ilog_test.gd`'s `_apply_occluder_building_colors`), so any
## future building with just a `MeshInstance3D` child "just works" without a
## building author having to hand-build a second mesh in the editor.

const SHADOW_MESH_NAME: String = "ShadowMeshInstance3D"

## Adds (if not already present) a shadow-only `MeshInstance3D` sibling of
## building_node's `MeshInstance3D` child: same mesh resource and transform,
## a plain opaque `StandardMaterial3D` (reusing the building's own
## `occluder_color` metadata if set, else a neutral gray - never visible in
## the color pass so the exact shade doesn't matter), and
## `cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY`. Also turns the
## original `MeshInstance3D`'s own shadow casting off, since the shadow-only
## sibling now casts the building's shadow instead. No-ops if building_node
## has no `MeshInstance3D` child or already has a shadow-only sibling
## (idempotent, safe to call more than once).
static func setup(building_node: Node) -> void:
	var mesh_instance: MeshInstance3D = building_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh_instance == null or mesh_instance.mesh == null:
		return
	if building_node.get_node_or_null(SHADOW_MESH_NAME) != null:
		return
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var shadow_mesh: MeshInstance3D = MeshInstance3D.new()
	shadow_mesh.name = SHADOW_MESH_NAME
	shadow_mesh.mesh = mesh_instance.mesh
	shadow_mesh.transform = mesh_instance.transform
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

	var shadow_material: StandardMaterial3D = StandardMaterial3D.new()
	shadow_material.albedo_color = building_node.get_meta("occluder_color", Color(0.5, 0.5, 0.5, 1.0))
	shadow_mesh.set_surface_override_material(0, shadow_material)

	building_node.add_child(shadow_mesh)
