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

## Sun/moon path (lighting pass follow-up, placeholders pending playtest; open-questions.md).
## The single DirectionalLight3D is the sun by day and the moon by night.
@export var sun_max_elevation_deg: float = 62.0
@export var moon_max_elevation_deg: float = 50.0
## Azimuth sweep (rotation_degrees.y) from rise to set, staged around FollowCamera's fixed
## 45 deg yaw so the sun stays on the camera's side of the sky.
@export var sun_yaw_rise_deg: float = -45.0
@export var sun_yaw_set_deg: float = 105.0
## Elevation band over which direct light fades in from the horizon (hides the sun/moon swap).
@export var horizon_fade_deg: float = 6.0
## Sun elevation by which sunlight has warmed from dawn_dusk to day color/energy.
@export var golden_hour_elevation_deg: float = 25.0
## Sun depth below the horizon at which twilight ends (sky/ambient fully night, moon fully on).
@export var twilight_depth_deg: float = 12.0
## Sun elevation above which sky/ambient are fully day.
@export var day_sky_elevation_deg: float = 15.0

## Light color/energy: night = moonlight, dawn_dusk = sun at the horizon, day = high sun.
@export var night_color: Color = Color(0.7, 0.78, 1.0)
@export var dawn_dusk_color: Color = Color(1.0, 0.62, 0.35)
@export var day_color: Color = Color(1.0, 0.97, 0.92)
@export var night_energy: float = 0.2
@export var dawn_dusk_energy: float = 0.75
@export var day_energy: float = 1.0

## WorldEnvironment sky/ambient keyframes, blended by sun elevation.
@export var night_sky_color: Color = Color(0.1, 0.14, 0.28)
@export var dawn_dusk_sky_color: Color = Color(0.96, 0.62, 0.42)
@export var day_sky_color: Color = Color(0.5294, 0.7294, 0.8588)
@export var night_ambient_color: Color = Color(0.45, 0.55, 0.85)
@export var dawn_dusk_ambient_color: Color = Color(0.9, 0.68, 0.58)
@export var day_ambient_color: Color = Color(0.75, 0.8, 0.9)
@export var night_ambient_energy: float = 0.2
@export var dawn_dusk_ambient_energy: float = 0.4
@export var day_ambient_energy: float = 0.5
