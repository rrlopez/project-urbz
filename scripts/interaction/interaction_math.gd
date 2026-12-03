class_name InteractionMath
extends RefCounted
## Pure, testable math helpers for nearest-interactable detection, distance
## thresholds and hold-to-confirm progress. No node/scene access.

## Picks the index of the nearest candidate position ahead of the player within
## radius and forward_fov_deg (centered on facing), or -1 if none qualify. Ties
## (equal distance) keep the first (lowest-index) candidate.
static func pick_nearest(player_pos: Vector3, facing: Vector3, candidates: Array, radius: float, fov_deg: float) -> int:
	var best_index: int = -1
	var best_distance: float = INF
	var half_fov_rad: float = deg_to_rad(fov_deg * 0.5)
	var flat_facing: Vector3 = Vector3(facing.x, 0.0, facing.z)
	if flat_facing.length() > 0.0001:
		flat_facing = flat_facing.normalized()
	for i in range(candidates.size()):
		var candidate_pos: Vector3 = candidates[i]
		var offset: Vector3 = candidate_pos - player_pos
		var flat_offset: Vector3 = Vector3(offset.x, 0.0, offset.z)
		var distance: float = flat_offset.length()
		if distance > radius:
			continue
		if distance > 0.0001 and flat_facing.length() > 0.0001:
			var angle: float = flat_facing.angle_to(flat_offset.normalized())
			if angle > half_fov_rad:
				continue
		if distance < best_distance:
			best_distance = distance
			best_index = i
	return best_index

## Returns true when dist is beyond threshold (used to decide whether auto-walk
## should trigger before an interaction can start).
static func is_far(dist: float, threshold: float) -> bool:
	return dist > threshold

## Returns held_s / required_s clamped to [0, 1] for a hold-to-confirm progress bar.
static func hold_progress(held_s: float, required_s: float) -> float:
	if required_s <= 0.0:
		return 1.0
	return clampf(held_s / required_s, 0.0, 1.0)
