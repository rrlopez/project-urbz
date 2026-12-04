extends Node3D
## Root script for the tabing_ilog_test district test scene. Instantiates the F2 input
## debug overlay and the F1 clock debug panel, both debug-build-only. Registers
## Locations with LocationService, bakes the district navmesh at runtime, and
## moves the player on EventBus.debug_teleport_requested (Step 8) or
## EventBus.fast_travel_requested (Step 17, FastTravel.travel; same handler,
## since both just need the player snapped to a known location's anchor).

const InputDebugOverlayScene: PackedScene = preload("res://scenes/ui/input_debug_overlay.tscn")
const DebugPanelScene: PackedScene = preload("res://scenes/ui/debug_panel.tscn")

## Frames to wait after a synchronous bake before trusting NavigationServer3D
## queries (empirically ~5 frames for this scene's geometry; see godot-api-notes.md).
const NAVMESH_SYNC_WAIT_FRAMES: int = 20

@onready var _navigation_region: NavigationRegion3D = $NavigationRegion3D
@onready var _locations: Node3D = $Locations
@onready var _npcs: Node3D = $Npcs
@onready var _player: CharacterBody3D = $Player

func _ready() -> void:
	if OS.is_debug_build():
		add_child(InputDebugOverlayScene.instantiate())
		add_child(DebugPanelScene.instantiate())
	get_node("/root/LocationService").register_areas(_locations)
	get_node("/root/EventBus").debug_teleport_requested.connect(_on_debug_teleport_requested)
	get_node("/root/EventBus").fast_travel_requested.connect(_on_debug_teleport_requested)
	await _bake_navigation()
	get_node("/root/NpcDirector").spawn_district(_npcs, "tabing_ilog")
	_consume_main_menu_handoff()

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
## source geometry can be parsed), then waits a further margin of frames for
## the navigation server's map to finish syncing (both empirically confirmed
## in godot-api-notes.md's Step 8 entry; querying before sync finishes
## silently returns Vector3.ZERO, not an error).
func _bake_navigation() -> void:
	await get_tree().process_frame
	_navigation_region.bake_navigation_mesh(false)
	for _i in range(NAVMESH_SYNC_WAIT_FRAMES):
		await get_tree().process_frame

## Moves the player to the requested location's default anchor, snapped to the
## navmesh, and zeroes velocity. No-ops (with LocationService's own warning)
## for an unknown location id.
func _on_debug_teleport_requested(location_id: String) -> void:
	var position: Vector3 = get_node("/root/LocationService").get_anchor_position(location_id)
	if position == Vector3.INF:
		return
	_player.global_position = position
	_player.velocity = Vector3.ZERO
