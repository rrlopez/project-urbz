class_name InteractionTuning
extends Resource
## Tunable interaction constants (detection, auto-walk, duration scaling, hold-to-
## confirm), loaded from a .tres resource instead of being hardcoded.

## Max distance (meters) at which an interactable is detected.
@export var detection_radius: float = 2.0
## Forward cone half-angle*2 (degrees) within which a detected target is considered.
@export var detection_fov_deg: float = 120.0
## Beyond this distance (meters) from a detected target, auto-walk triggers before interacting.
@export var auto_walk_threshold: float = 1.2
## Auto-walk stops this far (meters) from the target.
@export var auto_walk_stop_distance: float = 1.0
## Real seconds per in-game minute of an action's duration_min (clock system not built yet).
@export var seconds_per_game_minute: float = 0.25
## Upper bound (real seconds) on any single action's run time (e.g. caps "sleep").
@export var max_action_seconds: float = 5.0
## Real seconds required to hold interact on a "risky" action before it runs.
@export var hold_to_confirm_seconds: float = 1.0
