class_name GameClockAutoload
extends Node
## Autoload. Holds the authoritative game time (total in-game minutes since day 1
## 00:00), speed/pause state and any forced day-type override. Accumulates real
## time into game minutes in _process and emits EventBus time signals only on
## actual crossings. Registered after EventBus in project.godot [autoload].

@export var tuning: ClockTuning

## Total in-game minutes elapsed since day 1, 00:00 (day_index 1 = Jan 1).
var total_minutes: int = 0
## Index into tuning.speed_presets for the active (non-paused) speed; 1=1x, 2=2x, 3=4x.
var speed_index: int = 1
## True when the clock is not advancing; does not change speed_index.
var paused: bool = false
## Forced "weekday"/"weekend"/"payday" override, or "" for none. Cleared at midnight (D4).
var forced_day_type: String = ""

var _accum_minutes: float = 0.0
var _last_day_type: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if tuning == null:
		tuning = load("res://resources/clock_tuning.tres") as ClockTuning
	total_minutes = tuning.start_hour * 60
	_last_day_type = get_day_type()

func _process(delta: float) -> void:
	if paused:
		return
	var multiplier: float = tuning.speed_presets[speed_index]
	_accum_minutes += tuning.game_minutes_per_real_second * multiplier * delta
	var whole: int = int(_accum_minutes)
	if whole <= 0:
		return
	whole = mini(whole, tuning.max_catchup_minutes_per_frame)
	_accum_minutes -= whole
	advance_minutes(whole)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("time_toggle"):
		toggle_pause()
	elif event.is_action_pressed("time_slower"):
		decrease_speed()
	elif event.is_action_pressed("time_faster"):
		increase_speed()

## Returns the current day index (1-based; day 1 = tuning.start_month/start_day).
func get_day_index() -> int:
	return total_minutes / 1440 + 1

## Returns the current minute-of-day (0-1439).
func get_minute_of_day() -> int:
	return total_minutes % 1440

## Returns total_minutes plus the fractional minute accumulated toward the next tick, for
## smooth per-frame visuals (sun/sky motion). Gameplay logic should keep using total_minutes.
func get_total_minutes_float() -> float:
	return float(total_minutes) + _accum_minutes

## Returns the current day type ("weekday"/"weekend"/"payday"), applying forced_day_type.
func get_day_type() -> String:
	return ClockMath.day_type(get_day_index(), forced_day_type, tuning)

## Advances the clock by exactly n whole game minutes, emitting minute_changed for each
## minute and hour_changed/day_changed on crossings (used by normal playback and jump_hours).
func advance_minutes(n: int) -> void:
	var event_bus: Node = get_node("/root/EventBus")
	for _i in range(n):
		total_minutes += 1
		event_bus.minute_changed.emit(total_minutes)
		if total_minutes % 60 == 0:
			event_bus.hour_changed.emit((total_minutes / 60) % 24)
		if total_minutes % 1440 == 0:
			_on_day_crossed(event_bus)

## Jumps forward by n whole hours via advance_minutes, so minute_changed fires for each
## minute in between (D7).
func jump_hours(n: int) -> void:
	advance_minutes(n * 60)

## Jumps forward by n whole days, emitting only hour_changed/day_changed crossings plus
## one final minute_changed, skipping the per-minute spam a 1440x loop would cause (D7).
func jump_days(n: int) -> void:
	var event_bus: Node = get_node("/root/EventBus")
	var total_hours: int = n * 24
	for _i in range(total_hours):
		total_minutes += 60
		event_bus.hour_changed.emit((total_minutes / 60) % 24)
		if total_minutes % 1440 == 0:
			_on_day_crossed(event_bus)
	event_bus.minute_changed.emit(total_minutes)

## Sets (non-empty) or clears ("") a forced day-type override; emits day_type_changed if
## the computed day type actually changes. The override lasts until the next midnight (D4).
func force_day_type(type_or_empty: String) -> void:
	forced_day_type = type_or_empty
	_check_day_type_changed()

## Toggles paused without changing speed_index; emits time_speed_changed.
func toggle_pause() -> void:
	paused = not paused
	get_node("/root/EventBus").time_speed_changed.emit(speed_index, paused)

## Steps down one speed preset (clamped at 1x); emits time_speed_changed.
func decrease_speed() -> void:
	speed_index = ClockMath.prev_speed(speed_index, 1)
	get_node("/root/EventBus").time_speed_changed.emit(speed_index, paused)

## Steps up one speed preset (clamped at the fastest preset); emits time_speed_changed.
func increase_speed() -> void:
	speed_index = ClockMath.next_speed(speed_index, tuning.speed_presets.size() - 1)
	get_node("/root/EventBus").time_speed_changed.emit(speed_index, paused)

## Resets the clock to a fresh game's start time (tuning.start_hour on day 1),
## clearing any forced day type and pending speed/pause state (MainMenu's
## New Game, Step 20) without replaying minute_changed/hour_changed/day_changed.
func reset() -> void:
	paused = false
	speed_index = 1
	forced_day_type = ""
	set_total_minutes(tuning.start_hour * 60)

## Sets total_minutes directly without replaying minute_changed/hour_changed/
## day_changed (SaveManager.load_slot restore, Step 19): resets any pending
## fractional accumulation and recomputes _last_day_type so the next real
## tick's day_type_changed check has a correct baseline.
func set_total_minutes(n: int) -> void:
	total_minutes = n
	_accum_minutes = 0.0
	_last_day_type = get_day_type()

## Clears a day crossing: drops any forced type (D4: lasts until midnight), emits
## day_changed, and emits day_type_changed if the newly-computed type differs.
func _on_day_crossed(event_bus: Node) -> void:
	forced_day_type = ""
	event_bus.day_changed.emit(get_day_index())
	_check_day_type_changed(event_bus)

## Recomputes day type and emits day_type_changed if it differs from the cached value.
func _check_day_type_changed(event_bus: Node = null) -> void:
	var new_type: String = get_day_type()
	if new_type == _last_day_type:
		return
	_last_day_type = new_type
	var bus: Node = event_bus if event_bus != null else get_node("/root/EventBus")
	bus.day_type_changed.emit(new_type)
