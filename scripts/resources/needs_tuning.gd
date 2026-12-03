class_name NeedsTuning
extends Resource
## Tunable needs-consequence constants, loaded from a .tres resource instead of
## being hardcoded (D3: only energy-critical has a gameplay consequence).

## Walk/run speed multiplier applied while energy is critical.
@export var energy_critical_speed_multiplier: float = 0.6
## Blink period (seconds) for a critical need's HUD label.
@export var critical_blink_period: float = 0.5
