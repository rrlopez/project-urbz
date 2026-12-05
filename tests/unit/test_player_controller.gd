extends GutTest
## PlayerController.set_occlusion_silhouette (Step 21A occlusion): toggles the
## player's silhouette tint alpha via the shared SilhouetteMaterial's
## per-instance tint_color uniform.

const PlayerScene: PackedScene = preload("res://scenes/characters/player_placeholder.tscn")

var _player: PlayerController
var _mesh: MeshInstance3D

func before_each() -> void:
	_player = PlayerScene.instantiate()
	add_child_autofree(_player)
	_mesh = _player.get_node("MeshInstance3D")

func test_silhouette_alpha_zero_when_not_occluded() -> void:
	_player.set_occlusion_silhouette(false)
	var tint: Color = _mesh.get_instance_shader_parameter("tint_color")
	assert_eq(tint.a, 0.0)

func test_silhouette_alpha_nonzero_when_occluded() -> void:
	_player.set_occlusion_silhouette(true)
	var tint: Color = _mesh.get_instance_shader_parameter("tint_color")
	assert_gt(tint.a, 0.0)
