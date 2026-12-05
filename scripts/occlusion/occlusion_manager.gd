class_name OcclusionManager
extends Node
## District-scene node (not an autoload) that runs the camera-occlusion test
## each physics frame (world_layout.md 3.7): rays from tracked targets
## (player, current interaction/dialogue target, nearest NPCs) toward the
## camera against the `occluder` physics layer, per-building fade with
## ref-count + hold time, and tinted silhouettes of occluded characters.
## Also exposes request_cutaway/release_cutaway ref-count holders for a
## future seamless-cutaway interior system (world_layout.md section 4.1) to
## reuse without duplicating fade logic.

## 1-indexed physics layer (project.godot `layer_names/3d_physics/layer_3` =
## "occluder"); every node in the `occluder_building` group must have this
## bit set on its collision_layer.
const OCCLUDER_LAYER: int = 3
const OCCLUDER_MASK: int = 1 << (OCCLUDER_LAYER - 1)
## Ray length (meters) cast from a target along the camera's backward
## direction; generous enough to pass through any building in a district
## then some (placeholder; not exposed via OcclusionTuning per the plan's
## fixed field list - open-questions.md q2).
const RAY_LENGTH: float = 60.0

## Target ids used by _collect_target_nodes/OcclusionLogic.select_targets for
## the player and the current focus target, respectively; shared here so
## _physics_process can scope fade-triggering rays to just these two ids
## (NPC-triggered fade temporarily disabled, see _physics_process comment).
const PLAYER_TARGET_ID: String = "__player__"
const FOCUS_TARGET_ID: String = "__focus__"

@export var tuning: OcclusionTuning
@export var player_path: NodePath
@export var npcs_path: NodePath
@export var camera_path: NodePath

var _player: Node3D
var _npcs_root: Node
var _camera: Camera3D
var _focus_node: Node3D
## building_id (String) -> {"fade": float, "hold_remaining": float, "ref_count": int}.
var _building_state: Dictionary = {}
## building_id -> StaticBody3D/MeshInstance3D nodes, rebuilt each frame from
## the `occluder_building` group (tolerates freed/streamed-out buildings,
## open-questions.md q6).
var _building_nodes: Dictionary = {}
## Synthetic ref-count holders added by request_cutaway, merged into this
## frame's occlusion counts before step_fade (building_id -> hold count).
var _cutaway_holds: Dictionary = {}
## Last frame's per-target-id -> occluded (bool), so silhouettes only toggle
## on a change rather than every physics frame.
var _last_target_occluded: Dictionary = {}
## target_id -> Node3D for the currently selected tracked targets, rebuilt each frame.
var _target_nodes: Dictionary = {}

## Debug-only: last frame's ray segments (Array[Dictionary]{"from","to"}) and
## building_id -> ref_count, read by OcclusionDebug.
var debug_last_rays: Array = []
var debug_last_counts: Dictionary = {}

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/occlusion/occlusion_tuning.tres") as OcclusionTuning
	if not player_path.is_empty():
		_player = get_node(player_path) as Node3D
	if not npcs_path.is_empty():
		_npcs_root = get_node(npcs_path)
	if not camera_path.is_empty():
		_camera = get_node(camera_path) as Camera3D
	var event_bus: Node = get_node("/root/EventBus")
	if not event_bus.interact_target_changed.is_connected(_on_interact_target_changed):
		event_bus.interact_target_changed.connect(_on_interact_target_changed)

## Handler for EventBus.interact_target_changed: resolves the detected
## interactable/TalkArea to the Node3D it tracks for occlusion (the NPC
## parent for a TalkArea, the target itself otherwise). This is the project's
## only existing hook for "current interaction/dialogue target"
## (open-questions.md q4: no hook defines a distinct "quest target" yet).
func _on_interact_target_changed(target: Node) -> void:
	if target == null:
		_focus_node = null
		return
	if target is TalkArea:
		_focus_node = target.get_parent() as Node3D
	elif target is Node3D:
		_focus_node = target as Node3D
	else:
		_focus_node = null

func _physics_process(delta: float) -> void:
	if _player == null or _camera == null:
		return
	_target_nodes = _collect_target_nodes()
	var hits_by_target: Dictionary = {}
	var rays: Array = []
	var camera_dir: Vector3 = _camera.global_transform.basis.z
	for target_id in _target_nodes:
		# Fade-triggering rays are scoped to the player and the focus target
		# only, temporarily (open-questions.md 2026-12-04, "NPC-triggered fade
		# is temporarily disabled"): a building's resident/stationed NPC
		# (e.g. Lola Pacing at sari_sari_store's "counter" anchor, Kapitan Gar
		# at barangay_hall's "door" anchor) sits just outside its own
		# building's footprint in exactly the diagonal this fixed-pitch
		# camera's ray travels, so including NPC rays made that building
		# self-occlude from its own resident NPC regardless of the player's
		# position - the root cause of the false-positive fade bug
		# (confirmed via a headless repro using the real scene transforms and
		# FollowCamera rotation; camera-direction math and building collider/
		# mesh alignment were both verified correct and are NOT the cause).
		# OcclusionLogic.select_targets' nearest-NPC selection stays intact
		# (still unit-tested, still used by _collect_target_nodes) - NPCs
		# just don't get rays cast at all right now, so they also don't
		# toggle their own occlusion silhouette (no fade to show them
		# through), avoiding a stray translucent-silhouette-over-a-solid-wall
		# artifact while this is disabled.
		if target_id != PLAYER_TARGET_ID and target_id != FOCUS_TARGET_ID:
			continue
		var node: Node3D = _target_nodes[target_id]
		var buildings: Array = _cast_target_rays(node.global_position, camera_dir, rays)
		hits_by_target[target_id] = buildings

	var occluded_counts: Dictionary = OcclusionLogic.update_counts(_building_state, hits_by_target)
	for building_id in _cutaway_holds:
		occluded_counts[building_id] = occluded_counts.get(building_id, 0) + _cutaway_holds[building_id]

	_building_state = OcclusionLogic.step_fade(_building_state, occluded_counts, delta, tuning)
	_apply_building_fade()
	_apply_silhouettes(hits_by_target)

	debug_last_rays = rays
	debug_last_counts = {}
	for building_id in _building_state:
		debug_last_counts[building_id] = _building_state[building_id].get("ref_count", 0)

## Builds this frame's tracked-target id -> Node3D map: the player, the
## current focus target (if any), and the nearest tuning.max_tracked_npcs
## NPCs under npcs_path (selection delegated to OcclusionLogic.select_targets).
func _collect_target_nodes() -> Dictionary:
	var player_id: String = PLAYER_TARGET_ID
	var focus_id: String = FOCUS_TARGET_ID if _focus_node != null else ""
	var npc_candidates: Array = []
	var npc_lookup: Dictionary = {}
	if _npcs_root != null:
		for child in _npcs_root.get_children():
			if not (child is Node3D):
				continue
			if child == _focus_node:
				continue
			var npc_id: String = String(child.get_path())
			npc_candidates.append({"id": npc_id, "position": (child as Node3D).global_position})
			npc_lookup[npc_id] = child

	var focus_pos: Vector3 = _focus_node.global_position if _focus_node != null else Vector3.ZERO
	var selected_ids: Array = OcclusionLogic.select_targets(
		player_id, _player.global_position, focus_id, focus_pos, npc_candidates, tuning.max_tracked_npcs
	)
	var result: Dictionary = {}
	for id in selected_ids:
		if id == player_id:
			result[id] = _player
		elif id == focus_id:
			result[id] = _focus_node
		elif npc_lookup.has(id):
			result[id] = npc_lookup[id]
	return result

## Casts tuning.ray_heights rays from target_pos upward offsets toward the
## camera (along its backward basis.z, godot-api-notes.md 2026-12-04) against
## OCCLUDER_MASK, returning the deduped list of building ids hit. Appends
## each ray's {"from","to"} to `rays_out` for the debug overlay.
func _cast_target_rays(target_pos: Vector3, camera_dir: Vector3, rays_out: Array) -> Array:
	var space_state: PhysicsDirectSpaceState3D = get_viewport().get_world_3d().direct_space_state
	var hit_ids: Dictionary = {}
	for height in tuning.ray_heights:
		var from: Vector3 = target_pos + Vector3(0.0, height, 0.0)
		var to: Vector3 = from + camera_dir.normalized() * RAY_LENGTH
		rays_out.append({"from": from, "to": to})
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, OCCLUDER_MASK)
		var result: Dictionary = space_state.intersect_ray(query)
		if result.is_empty():
			continue
		var collider: Node = result.get("collider") as Node
		if collider == null:
			continue
		hit_ids[_building_id_for(collider)] = true
	return hit_ids.keys()

## Returns a building's stable id: its `building_id` metadata if set (every
## occluder_building convention node should have one), else its node name.
func _building_id_for(body: Node) -> String:
	if body.has_meta("building_id"):
		return String(body.get_meta("building_id"))
	return body.name

## Sets each currently-known building's `fade` instance shader parameter
## from _building_state, rediscovering nodes from the `occluder_building`
## group (tolerates a building freed/streamed out since last frame, per
## open-questions.md q6).
func _apply_building_fade() -> void:
	_building_nodes.clear()
	for node in get_tree().get_nodes_in_group("occluder_building"):
		if not is_instance_valid(node):
			continue
		_building_nodes[_building_id_for(node)] = node
	for building_id in _building_nodes:
		var node: Node = _building_nodes[building_id]
		var mesh: MeshInstance3D = node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh == null:
			continue
		var entry: Dictionary = _building_state.get(building_id, {})
		mesh.set_instance_shader_parameter("fade", entry.get("fade", 0.0))

## Toggles each tracked character's silhouette on/off based on whether any of
## its rays hit a building this frame, only calling set_occlusion_silhouette
## when that target's occluded state actually changed.
func _apply_silhouettes(hits_by_target: Dictionary) -> void:
	for target_id in _target_nodes:
		var node: Node3D = _target_nodes[target_id]
		if node == null or not is_instance_valid(node) or not node.has_method("set_occlusion_silhouette"):
			continue
		var occluded: bool = not (hits_by_target.get(target_id, []) as Array).is_empty()
		if _last_target_occluded.get(target_id, false) == occluded:
			continue
		_last_target_occluded[target_id] = occluded
		node.call("set_occlusion_silhouette", occluded)

## Adds a synthetic occlusion hold on building_id (ref count +1), keeping it
## faded regardless of whether any tracked target is actually behind it.
## Stub for a future seamless-cutaway interior system (world_layout.md 4.1)
## to call directly instead of duplicating fade logic; draws no cutaway
## visuals itself.
func request_cutaway(building_id: String) -> void:
	_cutaway_holds[building_id] = _cutaway_holds.get(building_id, 0) + 1

## Removes one synthetic hold added by request_cutaway(building_id); the
## hold count never drops below zero and is removed once it reaches zero.
func release_cutaway(building_id: String) -> void:
	if not _cutaway_holds.has(building_id):
		return
	_cutaway_holds[building_id] -= 1
	if _cutaway_holds[building_id] <= 0:
		_cutaway_holds.erase(building_id)
