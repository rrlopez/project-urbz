class_name MovementTuning
extends Resource
## Tunable movement constants for the player controller, loaded from a .tres resource
## instead of being hardcoded in player_controller.gd.

@export var walk_speed: float = 3.5
@export var run_speed: float = 6.0
@export var acceleration: float = 20.0
@export var deceleration: float = 25.0
