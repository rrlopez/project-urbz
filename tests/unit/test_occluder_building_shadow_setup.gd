extends GutTest
## Step 21A playtest bug fix (2026-12-04, godot-api-notes.md same-date entry):
## a faded `occluder_building`-group node's own shadow must stay full-strength
## regardless of its `fade` dither-discard state, since
## `occluder_building.gdshader`'s `discard` also discards shadow-map
## fragments. OccluderBuildingShadowSetup fixes this by adding a shadow-only
## duplicate mesh; these tests assert that mesh exists and is configured to
## always cast a full shadow, independent of the original mesh's fade state.

var _building: StaticBody3D

func before_each() -> void:
	_building = StaticBody3D.new()
	_building.name = "test_building"
	add_child_autofree(_building)
	_building.add_to_group("occluder_building")
	_building.set_meta("building_id", "test_building")
	_building.set_meta("occluder_color", Color(0.2, 0.4, 0.6, 1.0))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "MeshInstance3D"
	mesh.mesh = BoxMesh.new()
	_building.add_child(mesh)

func test_setup_adds_shadow_only_sibling_mesh() -> void:
	OccluderBuildingShadowSetup.setup(_building)
	var shadow_mesh: MeshInstance3D = _building.get_node_or_null("ShadowMeshInstance3D") as MeshInstance3D
	assert_not_null(shadow_mesh)
	assert_eq(shadow_mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

## The original, discard-faded MeshInstance3D must have its own shadow
## casting turned off (SHADOW_CASTING_SETTING_OFF), since the shadow-only
## sibling now casts the building's shadow instead - this is what actually
## stops the fade from affecting the shadow (the original mesh's discard
## logic no longer runs in the shadow pass at all).
func test_original_mesh_shadow_casting_is_off() -> void:
	OccluderBuildingShadowSetup.setup(_building)
	var mesh: MeshInstance3D = _building.get_node("MeshInstance3D")
	assert_eq(mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

## The shadow-only mesh shares the same mesh resource (same silhouette as the
## visible building) rather than an approximation, so the shadow it casts
## still matches the building's actual shape.
func test_shadow_mesh_shares_same_mesh_resource() -> void:
	OccluderBuildingShadowSetup.setup(_building)
	var mesh: MeshInstance3D = _building.get_node("MeshInstance3D")
	var shadow_mesh: MeshInstance3D = _building.get_node("ShadowMeshInstance3D")
	assert_eq(shadow_mesh.mesh, mesh.mesh)

## Calling setup() twice (e.g. a second _ready pass) must not add a second
## shadow-only sibling.
func test_setup_is_idempotent() -> void:
	OccluderBuildingShadowSetup.setup(_building)
	OccluderBuildingShadowSetup.setup(_building)
	var count: int = 0
	for child in _building.get_children():
		if child.name == "ShadowMeshInstance3D":
			count += 1
	assert_eq(count, 1)

## No MeshInstance3D child -> no-op, no error.
func test_setup_noop_without_mesh_instance() -> void:
	var bare: StaticBody3D = StaticBody3D.new()
	add_child_autofree(bare)
	OccluderBuildingShadowSetup.setup(bare)
	assert_eq(bare.get_child_count(), 0)
