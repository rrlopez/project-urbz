extends GutTest
## Covers NpcCharacter.set_faction_color (Step 21 readability pass): colors
## the capsule mesh by faction, falling back to Concrete Warm Gray for an
## unknown/empty faction.

const NpcCharacterScene: PackedScene = preload("res://scenes/npc/npc.tscn")

var _npc: NpcCharacter
var _mesh: MeshInstance3D

func before_each() -> void:
	_npc = NpcCharacterScene.instantiate()
	add_child_autofree(_npc)
	_mesh = _npc.get_node("MeshInstance3D")

func test_known_faction_sets_matching_albedo_color() -> void:
	_npc.set_faction_color("residents")
	var material: StandardMaterial3D = _mesh.material_override
	assert_eq(material.albedo_color, NpcCharacter.FACTION_COLORS["residents"])

func test_unknown_faction_falls_back_to_default_color() -> void:
	_npc.set_faction_color("not_a_real_faction")
	var material: StandardMaterial3D = _mesh.material_override
	assert_eq(material.albedo_color, NpcCharacter.DEFAULT_FACTION_COLOR)

func test_empty_faction_falls_back_to_default_color() -> void:
	_npc.set_faction_color("")
	var material: StandardMaterial3D = _mesh.material_override
	assert_eq(material.albedo_color, NpcCharacter.DEFAULT_FACTION_COLOR)

func test_occlusion_silhouette_tint_alpha_zero_when_not_occluded() -> void:
	_npc.set_faction_color("residents")
	_npc.set_occlusion_silhouette(false)
	var tint: Color = _mesh.get_instance_shader_parameter("tint_color")
	assert_eq(tint.a, 0.0)

func test_occlusion_silhouette_tinted_by_faction_when_occluded() -> void:
	_npc.set_faction_color("residents")
	_npc.set_occlusion_silhouette(true)
	var tint: Color = _mesh.get_instance_shader_parameter("tint_color")
	assert_gt(tint.a, 0.0)
	assert_eq(Color(tint.r, tint.g, tint.b), NpcCharacter.FACTION_COLORS["residents"])
