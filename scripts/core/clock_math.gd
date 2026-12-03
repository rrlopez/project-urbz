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

## Returns the DirectionalLight3D rotation_degrees.x for a sun that rises at sunrise_minute
## (-90 deg), is overhead halfway to sunset_minute (0 deg) and sets at sunset_minute
## (+90 deg), continuing linearly underneath through the night back to sunrise (D6).
static func sun_angle(minute_of_day: int, sunrise_minute: int, sunset_minute: int) -> float:
	var m: int = ((minute_of_day % 1440) + 1440) % 1440
	var day_length: int = sunset_minute - sunrise_minute
	var offset: int = ((m - sunrise_minute) % 1440 + 1440) % 1440
	var angle: float
	if offset <= day_length:
		angle = lerpf(-90.0, 90.0, float(offset) / float(day_length))
	else:
		var night_length: int = 1440 - day_length
		var night_offset: int = offset - day_length
		angle = lerpf(90.0, 270.0, float(night_offset) / float(night_length))
	if angle > 180.0:
		angle -= 360.0
	return angle

## Returns the directional light color for minute_of_day, blending night -> dawn/dusk warm ->
## day across the transition windows defined in tuning (D6).
static func sun_color(minute_of_day: int, tuning: ClockTuning) -> Color:
	return _sun_lerp(minute_of_day, tuning, tuning.night_color, tuning.dawn_dusk_color, tuning.day_color)

## Returns the directional light energy multiplier for minute_of_day (D6).
static func sun_energy(minute_of_day: int, tuning: ClockTuning) -> float:
	var night: Color = Color(tuning.night_energy, 0.0, 0.0)
	var dawn: Color = Color(tuning.dawn_dusk_energy, 0.0, 0.0)
	var day: Color = Color(tuning.day_energy, 0.0, 0.0)
	return _sun_lerp(minute_of_day, tuning, night, dawn, day).r

## Shared blend logic for sun_color/sun_energy across the night/dawn/day/dusk windows.
static func _sun_lerp(minute_of_day: int, tuning: ClockTuning, night_val: Color, warm_val: Color, day_val: Color) -> Color:
	var m: int = ((minute_of_day % 1440) + 1440) % 1440
	if m >= tuning.night_start_minute or m < tuning.night_end_minute:
		return night_val
	if m < tuning.day_start_minute:
		var t: float = float(m - tuning.night_end_minute) / float(tuning.day_start_minute - tuning.night_end_minute)
		return _half_lerp(night_val, warm_val, day_val, t)
	if m < tuning.day_end_minute:
		return day_val
	var t2: float = float(m - tuning.day_end_minute) / float(tuning.night_start_minute - tuning.day_end_minute)
	return _half_lerp(day_val, warm_val, night_val, t2)

## Blends from -> mid -> to across t in [0,1], mid at t=0.5.
static func _half_lerp(from_val: Color, mid_val: Color, to_val: Color, t: float) -> Color:
	if t < 0.5:
		return from_val.lerp(mid_val, t * 2.0)
	return mid_val.lerp(to_val, (t - 0.5) * 2.0)

## 1-based day-of-year (no leap years) for a given month/day.
static func _day_of_year(month: int, day: int) -> int:
	var total: int = day
	for i in range(month - 1):
		total += DAYS_IN_MONTH[i]
	return total
