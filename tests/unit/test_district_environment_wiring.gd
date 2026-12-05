extends GutTest
## Headless-load check for tabing_ilog_test.tscn (lighting pass): confirms the shared
## district_environment.tres resource and the new EnvironmentLighting node load and wire
## up with no scene errors (Godot already fails loudly on a broken NodePath/script).

var _scene: Node3D

func before_each() -> void:
	_scene = load("res://scenes/districts/tabing_ilog_test.tscn").instantiate()
	add_child(_scene)
	for _i in range(5):
		await get_tree().process_frame
	get_node("/root/NpcDirector")._despawn_district("tabing_ilog")

func after_each() -> void:
	_scene.queue_free()
	for _i in range(10):
		await get_tree().process_frame

func test_world_environment_uses_shared_district_environment_resource() -> void:
	var world_environment: WorldEnvironment = _scene.get_node("WorldEnvironment")
	assert_not_null(world_environment.environment)
	assert_eq(world_environment.environment.resource_path, "res://resources/world/district_environment.tres")

func test_environment_lighting_node_present_and_wired() -> void:
	var env_lighting: EnvironmentLighting = _scene.get_node("EnvironmentLighting")
	assert_not_null(env_lighting)
	assert_not_null(env_lighting._world_environment)
