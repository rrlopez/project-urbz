class_name NpcAnchorSpread
extends RefCounted
## Pure helper (no scene/navmesh dependency, easy to unit test) that spreads
## NPCs sharing one resolved schedule anchor into an evenly spaced ring
## around it, instead of all converging on the exact same point.

## Returns anchor_pos unchanged if index_in_group/group_size don't call for a
## spread (a lone NPC, or radius 0); otherwise returns a point `radius` away
## from anchor_pos, at the angle index_in_group's even share of the full
## circle (group_size slices), keeping anchor_pos's y. Callers that need the
## result snapped back onto the navmesh (NpcDirector) must do that themselves
## after calling this.
static func resolve_offset_position(anchor_pos: Vector3, index_in_group: int, group_size: int, radius: float) -> Vector3:
	if group_size <= 1 or radius <= 0.0:
		return anchor_pos
	var angle: float = (float(index_in_group) / float(group_size)) * TAU
	return anchor_pos + Vector3(cos(angle), 0.0, sin(angle)) * radius
