class_name OcclusionLogic
extends RefCounted
## Pure, scene-free occlusion math (world_layout.md 3.7): which targets are
## tracked, how per-building ref counts are tallied from this frame's ray
## hits, and how each building's fade value steps toward/away from
## tuning.fade_alpha with a hold timer. OcclusionManager owns the scene-side
## raycasting and calls these each physics frame; unit-tested directly.

## Returns the ids to track this frame: the player, the focus target (current
## interaction/dialogue/quest target, if any and distinct from the player),
## and the nearest `max_n` npcs to player_pos (by straight-line distance,
## ascending, ties broken by input order). `npcs` is an Array of
## Dictionary{"id": String, "position": Vector3}.
static func select_targets(player_id: String, player_pos: Vector3, focus_id: String, focus_pos: Vector3, npcs: Array, max_n: int) -> Array:
	var ids: Array = [player_id]
	if focus_id != "" and focus_id != player_id:
		ids.append(focus_id)
	var sortable: Array = []
	for npc in npcs:
		var npc_id: String = npc.get("id", "")
		if npc_id == player_id or npc_id == focus_id or npc_id == "":
			continue
		var npc_pos: Vector3 = npc.get("position", Vector3.ZERO)
		sortable.append({"id": npc_id, "distance": player_pos.distance_to(npc_pos)})
	sortable.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["distance"] < b["distance"])
	var take: int = min(max_n, sortable.size())
	for i in range(take):
		ids.append(sortable[i]["id"])
	return ids

## Tallies this frame's per-building ref count from `hits_by_target`
## (Dictionary target_id -> Array[building_id], the buildings that target's
## rays hit this frame, deduped). Buildings present in `prev` (last frame's
## counts) but absent from this frame's hits are carried over at count 0, so
## step_fade still sees them and can run their hold timer/fade-out instead of
## instantly forgetting them.
static func update_counts(prev: Dictionary, hits_by_target: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for building_id in prev:
		counts[building_id] = 0
	for target_id in hits_by_target:
		var buildings: Array = hits_by_target[target_id]
		for building_id in buildings:
			counts[building_id] = counts.get(building_id, 0) + 1
	return counts

## Steps each building's fade state one frame. `state` is this building's
## persistent Dictionary{"fade": float, "hold_remaining": float} from the
## previous call (or {} for a never-seen building). `ref_count` is this
## frame's tally (0 means currently unoccluded by any tracked target, but a
## cutaway hold or hold_time may keep it faded a little longer). Returns the
## updated {"fade": float, "hold_remaining": float, "ref_count": int}, or null
## once the building has fully unfaded with no ref and no hold remaining (so
## callers can drop it from their persistent state Dictionary).
static func step_building_fade(state: Dictionary, ref_count: int, delta: float, tuning: OcclusionTuning) -> Variant:
	var fade: float = state.get("fade", 0.0)
	var hold_remaining: float = state.get("hold_remaining", 0.0)
	if ref_count > 0:
		hold_remaining = tuning.hold_time
		fade = minf(fade + tuning.fade_speed * delta, tuning.fade_alpha)
	else:
		hold_remaining = maxf(hold_remaining - delta, 0.0)
		if hold_remaining <= 0.0:
			fade = maxf(fade - tuning.fade_speed * delta, 0.0)
	if ref_count <= 0 and hold_remaining <= 0.0 and fade <= 0.0:
		return null
	return {"fade": fade, "hold_remaining": hold_remaining, "ref_count": ref_count}

## Steps every building present in `occluded` (this frame's counts, from
## update_counts) using its entry in `state` (last frame's per-building
## state, from a previous call to this function). Returns the new state
## Dictionary (buildings that fully un-faded this frame are dropped).
static func step_fade(state: Dictionary, occluded: Dictionary, delta: float, tuning: OcclusionTuning) -> Dictionary:
	var new_state: Dictionary = {}
	for building_id in occluded:
		var ref_count: int = occluded[building_id]
		var prev_entry: Dictionary = state.get(building_id, {})
		var stepped: Variant = step_building_fade(prev_entry, ref_count, delta, tuning)
		if stepped != null:
			new_state[building_id] = stepped
	return new_state
