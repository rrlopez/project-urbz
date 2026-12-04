class_name NpcSpawnGuard
extends RefCounted
## Pure helper (no scene/navmesh dependency, easy to unit test) that keeps a
## resolved schedule anchor from landing on top of the player.

## Returns anchor_pos unchanged if it's already min_distance (meters, measured
## on the XZ plane) or farther from player_pos; otherwise returns a position
## min_distance from player_pos, in anchor_pos's horizontal direction from the
## player (or an arbitrary direction if anchor_pos and player_pos coincide),
## keeping anchor_pos's y. Callers that need the result snapped back onto the
## navmesh (NpcDirector) must do that themselves after calling this.
static func resolve_safe_position(anchor_pos: Vector3, player_pos: Vector3, min_distance: float) -> Vector3:
	if min_distance <= 0.0:
		return anchor_pos
	var delta: Vector3 = Vector3(anchor_pos.x - player_pos.x, 0.0, anchor_pos.z - player_pos.z)
	if delta.length() >= min_distance:
		return anchor_pos
	var direction: Vector3 = delta.normalized() if delta.length() > 0.001 else Vector3(1, 0, 0)
	var pushed: Vector3 = player_pos + direction * min_distance
	return Vector3(pushed.x, anchor_pos.y, pushed.z)
