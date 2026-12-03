class_name ClockTuning
extends Resource
## Tunable clock/calendar constants (pacing, calendar start, payday, sun keyframes),
## loaded from a .tres resource instead of being hardcoded in game_clock.gd (D1-D6).

## In-game minutes advanced per real second at 1x speed (D1: 1x = 24-min real day).
@export var game_minutes_per_real_second: float = 1.0
## Speed multipliers indexed by speed_index; index 0 is a reserved "paused" placeholder
## (actual pausing is the separate GameClock.paused bool, D2); 1=1x, 2=2x, 3=4x.
@export var speed_presets: PackedFloat32Array = [0.0, 1.0, 2.0, 4.0]
## Calendar start: day_index 1 = this month/day/weekday, hour (D3).
@export var start_month: int = 1
@export var start_day: int = 1
@export var start_hour: int = 7
## 0 = Monday ... 6 = Sunday; weekday of day_index 1 (D3).
@export var start_weekday: int = 0
## Upper bound on minutes advanced in a single _process frame (large-delta catch-up guard).
@export var max_catchup_minutes_per_frame: int = 120

## Sun angle keyframes (minute-of-day): rise, overhead, set (D6). Overhead is implied as
## the midpoint and not used directly by ClockMath.sun_angle, kept here for documentation.
@export var sunrise_minute: int = 360
@export var sun_overhead_minute: int = 720
@export var sunset_minute: int = 1080

## Sun color/energy transition windows (minute-of-day), night 18:30-05:30 (D6).
@export var night_end_minute: int = 330
@export var day_start_minute: int = 390
@export var day_end_minute: int = 1050
@export var night_start_minute: int = 1110

@export var night_color: Color = Color(0.1, 0.15, 0.35)
@export var dawn_dusk_color: Color = Color(1.0, 0.55, 0.25)
@export var day_color: Color = Color(1.0, 1.0, 1.0)
@export var night_energy: float = 0.15
@export var dawn_dusk_energy: float = 0.5
@export var day_energy: float = 1.0
