class_name NpcSpawnTuning
extends Resource
## Tunable NPC spawn/snap constants, loaded from a .tres resource instead of
## being hardcoded.

## Minimum horizontal distance (meters) an NPC must keep from the player when
## snapped (spawn, district activation, big clock jump), so a schedule anchor
## that happens to land near the player's spawn point doesn't put an NPC on
## top of them (Step 21 bug: NPC spawned at the player's exact start position).
@export var min_distance_from_player: float = 1.5
