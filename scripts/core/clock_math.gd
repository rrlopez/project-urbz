class_name ClockMath
extends RefCounted
## Pure, static date/time/sun math for the game clock. No state, no autoload
## access — GameClock (scripts/core/game_clock.gd) holds the state and calls
## into this. Calendar: day_index 1 = Monday, Jan 1; 365-day year, no leap,
## wraps after Dec 31 (D3).

const DAYS_IN_MONTH: PackedInt32Array = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const WEEKDAY_KEYS: PackedStringArray = [
	"day.monday", "day.tuesday", "day.wednesday", "day.thursday",
	"day.friday", "day.saturday", "day.sunday",
]
const MONTH_KEYS: PackedStringArray = [
	"month.1", "month.2", "month.3", "month.4", "month.5", "month.6",
	"month.7", "month.8", "month.9", "month.10", "month.11", "month.12",
]

## Formats a minute-of-day (0-1439) as "HH:MM".
static func format_hhmm(minute_of_day: int) -> String:
	var m: int = ((minute_of_day % 1440) + 1440) % 1440
	return "%02d:%02d" % [m / 60, m % 60]

## Converts a 1-based day_index (1 = start_month/start_day) into {"month": int, "day": int},
## wrapping every 365 days (no leap years, D3).
static func date_from_day(day_index: int, start_month: int = 1, start_day: int = 1) -> Dictionary:
	var start_day_of_year: int = _day_of_year(start_month, start_day)
	var day_of_year: int = ((start_day_of_year - 1 + day_index - 1) % 365 + 365) % 365 + 1
	var month: int = 1
	var remaining: int = day_of_year
	for i in range(DAYS_IN_MONTH.size()):
		if remaining <= DAYS_IN_MONTH[i]:
			month = i + 1
			break
		remaining -= DAYS_IN_MONTH[i]
	return {"month": month, "day": remaining}

## Returns 0 (Monday) through 6 (Sunday) for a given day_index and the weekday of day 1.
static func weekday(day_index: int, start_weekday: int = 0) -> int:
	return ((start_weekday + day_index - 1) % 7 + 7) % 7

## Returns true if month/day is the 15th or the last day of the month (PH semi-monthly payday, D4).
static func is_payday(month: int, day: int) -> bool:
	return day == 15 or day == DAYS_IN_MONTH[month - 1]

## Returns "weekday", "weekend" or "payday" for day_index: forced overrides everything;
## otherwise payday overrides weekend (D4); otherwise Sat/Sun is weekend.
static func day_type(day_index: int, forced: String, tuning: ClockTuning) -> String:
	if not forced.is_empty():
		return forced
	var date: Dictionary = date_from_day(day_index, tuning.start_month, tuning.start_day)
	if is_payday(date.month, date.day):
		return "payday"
	var wd: int = weekday(day_index, tuning.start_weekday)
	if wd == 5 or wd == 6:
		return "weekend"
	return "weekday"

## Returns the season.* localization key for a given month/day (D5 boundaries).
static func season(month: int, _day: int) -> String:
	if month >= 1 and month <= 3:
		return "season.dry"
	if month >= 4 and month <= 5:
		return "season.fiesta"
	if month >= 6 and month <= 9:
		return "season.rainy"
	if month >= 10 and month <= 11:
		return "season.election"
	return "season.late_year"

## Returns true for the rainy/typhoon window (Jun-Oct inclusive; Oct is also election season, D5).
static func is_rainy(month: int) -> bool:
	return month >= 6 and month <= 10

## Steps a speed preset index up by one, clamped to max_index.
static func next_speed(index: int, max_index: int) -> int:
	return mini(index + 1, max_index)

## Steps a speed preset index down by one, clamped to min_index.
static func prev_speed(index: int, min_index: int) -> int:
	return maxi(index - 1, min_index)

## Signed sun elevation in degrees: 0 at sunrise, tuning.sun_max_elevation_deg halfway to
## sunset, 0 at sunset, then mirrored below the horizon through the night (lowest at solar
## midnight). minute_of_day may be fractional for smooth per-frame motion.
static func sun_elevation(minute_of_day: float, tuning: ClockTuning) -> float:
	var day_progress: float = _day_progress(minute_of_day, tuning)
	if day_progress >= 0.0:
		return tuning.sun_max_elevation_deg * sin(day_progress * PI)
	return -tuning.sun_max_elevation_deg * sin(_night_progress(minute_of_day, tuning) * PI)

## Moon elevation in degrees: 0 at sunset, tuning.moon_max_elevation_deg at solar midnight,
## 0 at sunrise; always 0 while the sun is up.
static func moon_elevation(minute_of_day: float, tuning: ClockTuning) -> float:
	if _day_progress(minute_of_day, tuning) >= 0.0:
		return 0.0
	return tuning.moon_max_elevation_deg * sin(_night_progress(minute_of_day, tuning) * PI)

## DirectionalLight3D rotation_degrees for minute_of_day: the sun by day, the moon by night,
## each arcing from sun_yaw_rise_deg to sun_yaw_set_deg. Pitch is -elevation, because a
## Godot light shines along its -Z (0 = horizontal, -90 = straight down).
static func light_rotation_degrees(minute_of_day: float, tuning: ClockTuning) -> Vector3:
	var day_progress: float = _day_progress(minute_of_day, tuning)
	if day_progress >= 0.0:
		var sun_yaw: float = lerpf(tuning.sun_yaw_rise_deg, tuning.sun_yaw_set_deg, day_progress)
		return Vector3(-sun_elevation(minute_of_day, tuning), sun_yaw, 0.0)
	var moon_yaw: float = lerpf(tuning.sun_yaw_rise_deg, tuning.sun_yaw_set_deg, _night_progress(minute_of_day, tuning))
	return Vector3(-moon_elevation(minute_of_day, tuning), moon_yaw, 0.0)

## Directional light color: warm dawn_dusk_color with the sun at the horizon, easing to
## day_color by golden_hour_elevation_deg; moonlight (night_color) while the sun is down.
static func light_color(minute_of_day: float, tuning: ClockTuning) -> Color:
	var elevation: float = sun_elevation(minute_of_day, tuning)
	if elevation < 0.0:
		return tuning.night_color
	return tuning.dawn_dusk_color.lerp(tuning.day_color, smoothstep(0.0, tuning.golden_hour_elevation_deg, elevation))

## Directional light energy: the sun eases dawn_dusk_energy -> day_energy as it climbs, the
## moon (night_energy) fades in as twilight ends. Both are 0 at the horizon, which hides the
## light's sun-to-moon direction swap at sunset and sunrise.
static func light_energy(minute_of_day: float, tuning: ClockTuning) -> float:
	var elevation: float = sun_elevation(minute_of_day, tuning)
	if elevation >= 0.0:
		var sun: float = lerpf(tuning.dawn_dusk_energy, tuning.day_energy, smoothstep(0.0, tuning.golden_hour_elevation_deg, elevation))
		return sun * smoothstep(0.0, tuning.horizon_fade_deg, elevation)
	var night_amount: float = smoothstep(0.0, tuning.twilight_depth_deg, -elevation)
	var moon_fade: float = smoothstep(0.0, tuning.horizon_fade_deg, moon_elevation(minute_of_day, tuning))
	return tuning.night_energy * night_amount * moon_fade

## WorldEnvironment background color by sun elevation: dawn_dusk warm at the horizon, day
## above day_sky_elevation_deg, night below -twilight_depth_deg.
static func sky_color(minute_of_day: float, tuning: ClockTuning) -> Color:
	return _elevation_blend_color(sun_elevation(minute_of_day, tuning), tuning, tuning.night_sky_color, tuning.dawn_dusk_sky_color, tuning.day_sky_color)

## WorldEnvironment ambient light color by sun elevation (same bands as sky_color).
static func ambient_color(minute_of_day: float, tuning: ClockTuning) -> Color:
	return _elevation_blend_color(sun_elevation(minute_of_day, tuning), tuning, tuning.night_ambient_color, tuning.dawn_dusk_ambient_color, tuning.day_ambient_color)

## WorldEnvironment ambient light energy by sun elevation (same bands as sky_color).
static func ambient_energy(minute_of_day: float, tuning: ClockTuning) -> float:
	var elevation: float = sun_elevation(minute_of_day, tuning)
	if elevation >= 0.0:
		return lerpf(tuning.dawn_dusk_ambient_energy, tuning.day_ambient_energy, smoothstep(0.0, tuning.day_sky_elevation_deg, elevation))
	return lerpf(tuning.dawn_dusk_ambient_energy, tuning.night_ambient_energy, smoothstep(0.0, tuning.twilight_depth_deg, -elevation))

## Blends warm -> day above the horizon and warm -> night below it, by signed sun elevation.
static func _elevation_blend_color(elevation: float, tuning: ClockTuning, night_val: Color, warm_val: Color, day_val: Color) -> Color:
	if elevation >= 0.0:
		return warm_val.lerp(day_val, smoothstep(0.0, tuning.day_sky_elevation_deg, elevation))
	return warm_val.lerp(night_val, smoothstep(0.0, tuning.twilight_depth_deg, -elevation))

## 0..1 progress from sunrise to sunset, or -1.0 while the sun is down.
static func _day_progress(minute_of_day: float, tuning: ClockTuning) -> float:
	var m: float = fposmod(minute_of_day, 1440.0)
	if m < tuning.sunrise_minute or m > tuning.sunset_minute:
		return -1.0
	return (m - tuning.sunrise_minute) / float(tuning.sunset_minute - tuning.sunrise_minute)

## 0..1 progress from sunset to the next sunrise (meaningful only while the sun is down).
static func _night_progress(minute_of_day: float, tuning: ClockTuning) -> float:
	var night_length: float = 1440.0 - float(tuning.sunset_minute - tuning.sunrise_minute)
	return fposmod(minute_of_day - tuning.sunset_minute, 1440.0) / night_length

## 1-based day-of-year (no leap years) for a given month/day.
static func _day_of_year(month: int, day: int) -> int:
	var total: int = day
	for i in range(month - 1):
		total += DAYS_IN_MONTH[i]
	return total
