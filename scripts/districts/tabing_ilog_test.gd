extends Node3D
## Root script for the tabing_ilog_test district test scene. Instantiates the F2 input
## debug overlay and the F1 clock debug panel, both debug-build-only. Registers
## Locations with LocationService, bakes the district navmesh at runtime, and
## moves the player on EventBus.debug_teleport_requested (Step 8) or
## EventBus.fast_travel_requested (Step 17, FastTravel.travel; same handler,
## since both just need the player snapped to a known location's anchor).

const InputDebugOverlayScene: PackedScene = preload("res://scenes/ui/input_debug_overlay.tscn")
const DebugPanelScene: PackedScene = preload("res://scenes/ui/debug_panel.tscn")
const OcclusionDebugScene: PackedScene = preload("res://scenes/ui/occlusion_debug.tscn")
const MechanicsLabScene: PackedScene = preload("res://scenes/ui/mechanics_lab.tscn")
const PerkChoicePopupScene: PackedScene = preload("res://scenes/ui/perk_choice_popup.tscn")

## Max frames to wait for NavigationServer3D's map sync before trusting its
## queries; a fixed wait of this many frames used to be used unconditionally,
## but became flaky once Step 21 added more building geometry to bake (actual
## sync time depends on bake load, not a fixed frame count, and in the test
## suite several unrelated scenes' regions can share one process-wide default
## navigation map, so map_get_iteration_id can bump from another scene's bake
## before this one's own geometry has synced). This cap is only reached (and
## logged) if sync hasn't happened by then.
const NAVMESH_SYNC_MAX_WAIT_FRAMES: int = 1000

@onready var _navigation_region: NavigationRegion3D = $NavigationRegion3D
@onready var _locations: Node3D = $Locations
@onready var _npcs: Node3D = $Npcs
@onready var _player: CharacterBody3D = $Player
@onready var _occlusion_manager: OcclusionManager = $OcclusionManager

func _ready() -> void:
	if OS.is_debug_build():
		add_child(InputDebugOverlayScene.instantiate())
		add_child(DebugPanelScene.instantiate())
		add_child(MechanicsLabScene.instantiate())
		var occlusion_debug: OcclusionDebug = OcclusionDebugScene.instantiate()
		occlusion_debug.manager_path = NodePath("..")
		_occlusion_manager.add_child(occlusion_debug)
	add_child(PerkChoicePopupScene.instantiate())
	_apply_occluder_building_colors()
	_setup_occluder_building_shadows()
	get_node("/root/LocationService").register_areas(_locations)
	get_node("/root/EventBus").debug_teleport_requested.connect(_on_debug_teleport_requested)
	get_node("/root/EventBus").fast_travel_requested.connect(_on_debug_teleport_requested)
	await _bake_navigation()
	get_node("/root/NpcDirector").spawn_district(_npcs, "tabing_ilog")
	_consume_main_menu_handoff()

## One-time setup for the `occluder_building` group's shared ShaderMaterial
## (Step 21A, world_layout.md 3.7): every building keeps its distinct
## per-building color via its `occluder_color` metadata, applied as the
## occluder_building.gdshader's `albedo_color` instance uniform (the
## `fade` instance uniform defaults to 0.0 and is driven every frame by
## OcclusionManager instead).
func _apply_occluder_building_colors() -> void:
	for node in get_tree().get_nodes_in_group("occluder_building"):
		var mesh: MeshInstance3D = node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh == null or not node.has_meta("occluder_color"):
			continue
		mesh.set_instance_shader_parameter("albedo_color", node.get_meta("occluder_color"))

## One-time setup for the `occluder_building` group's shadow-only duplicate
## meshes (Step 21A playtest bug fix, 2026-12-04): see
## OccluderBuildingShadowSetup for why a fading building needs a second,
## non-fading mesh to keep casting its full shadow.
func _setup_occluder_building_shadows() -> void:
	for node in get_tree().get_nodes_in_group("occluder_building"):
		OccluderBuildingShadowSetup.setup(node)

## Resolves whatever MainMenu asked for before swapping to this scene (Step
## 20): a pending save slot to load (SaveManager.pending_load_slot, Continue/
## Load) takes priority over a plain new-game start (GameState.is_new_game,
## New Game), since both can't be true at once, but only one needs handling.
## Both are one-shot transient fields, not part of the save shape, read here
## rather than via a cross-scene `await` (godot-api-notes.md 2026-12-04).
func _consume_main_menu_handoff() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	var pending_slot: int = save_manager.consume_pending_load_slot()
	if pending_slot >= 0:
		save_manager.load_slot(pending_slot)
		return
	if get_node("/root/GameState").consume_new_game_flag():
		get_node("/root/EventBus").game_started_new.emit()

## Bakes the NavigationRegion3D's navmesh one frame after _ready (a freshly
## added NavigationRegion3D must be in the tree for a full frame before its
## source geometry can be parsed), then polls an actual query against the
## result (querying before sync finishes silently returns Vector3.ZERO, not an
## error; godot-api-notes.md's Step 8 entry) instead of trusting a fixed wait,
## capped at NAVMESH_SYNC_MAX_WAIT_FRAMES. Probes with the barangay_hall/door
## anchor (far from the world origin, so an unsynced (0,0,0) is unambiguous)
## rather than map_get_iteration_id, since that counter is shared process-wide
## and can be bumped by an unrelated scene's own bake.
func _bake_navigation() -> void:
	await get_tree().process_frame
	_navigation_region.bake_navigation_mesh(false)
	var location_service: Node = get_node("/root/LocationService")
	var waited: int = 0
	while location_service.get_anchor_position("barangay_hall", "door") == Vector3.ZERO and waited < NAVMESH_SYNC_MAX_WAIT_FRAMES:
		await get_tree().process_frame
		waited += 1
	if waited >= NAVMESH_SYNC_MAX_WAIT_FRAMES:
		push_warning("TabingIlogTest: navmesh sync didn't complete within %d frames" % NAVMESH_SYNC_MAX_WAIT_FRAMES)

## Moves the player to the requested location's default anchor, snapped to the
## navmesh, and zeroes velocity. No-ops (with LocationService's own warning)
## for an unknown location id.
func _on_debug_teleport_requested(location_id: String) -> void:
	var position: Vector3 = get_node("/root/LocationService").get_anchor_position(location_id)
	if position == Vector3.INF:
		return
	_player.global_position = position
	_player.velocity = Vector3.ZERO
