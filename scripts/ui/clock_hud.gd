class_name ClockHud
extends CanvasLayer
## Top-right HUD showing day/weekday/date/season, HH:MM and speed, with three
## focusable buttons (pause, slower, faster) wired to GameClock. Text only (D10).

@onready var _date_label: Label = $Panel/VBox/DateLabel
@onready var _time_label: Label = $Panel/VBox/TimeLabel
@onready var _speed_label: Label = $Panel/VBox/SpeedLabel
@onready var _pause_button: Button = $Panel/VBox/Buttons/PauseButton
@onready var _slower_button: Button = $Panel/VBox/Buttons/SlowerButton
@onready var _faster_button: Button = $Panel/VBox/Buttons/FasterButton

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.minute_changed.connect(_on_minute_changed)
	event_bus.time_speed_changed.connect(_on_speed_changed)
	_pause_button.pressed.connect(_on_pause_pressed)
	_slower_button.pressed.connect(_on_slower_pressed)
	_faster_button.pressed.connect(_on_faster_pressed)
	_slower_button.text = ObjectLoader.get_text("ui.clock.slower")
	_faster_button.text = ObjectLoader.get_text("ui.clock.faster")
	_pause_button.focus_neighbor_right = _pause_button.get_path_to(_slower_button)
	_slower_button.focus_neighbor_left = _slower_button.get_path_to(_pause_button)
	_slower_button.focus_neighbor_right = _slower_button.get_path_to(_faster_button)
	_faster_button.focus_neighbor_left = _faster_button.get_path_to(_slower_button)
	var game_clock: Node = get_node("/root/GameClock")
	_refresh(game_clock.total_minutes, game_clock.speed_index, game_clock.paused)

## Handler for EventBus.minute_changed; refreshes the date/time labels.
func _on_minute_changed(total_minutes: int) -> void:
	var game_clock: Node = get_node("/root/GameClock")
	_refresh(total_minutes, game_clock.speed_index, game_clock.paused)

## Handler for EventBus.time_speed_changed; refreshes the speed label/buttons.
func _on_speed_changed(speed_index: int, paused: bool) -> void:
	var game_clock: Node = get_node("/root/GameClock")
	_refresh(game_clock.total_minutes, speed_index, paused)

func _on_pause_pressed() -> void:
	get_node("/root/GameClock").toggle_pause()

func _on_slower_pressed() -> void:
	get_node("/root/GameClock").decrease_speed()

func _on_faster_pressed() -> void:
	get_node("/root/GameClock").increase_speed()

## Rebuilds the date/time/speed labels and pause button text from clock state.
func _refresh(total_minutes: int, speed_index: int, paused: bool) -> void:
	var game_clock: Node = get_node("/root/GameClock")
	var tuning: ClockTuning = game_clock.tuning
	var day_index: int = total_minutes / 1440 + 1
	var minute_of_day: int = total_minutes % 1440
	var date: Dictionary = ClockMath.date_from_day(day_index, tuning.start_month, tuning.start_day)
	var wd: int = ClockMath.weekday(day_index, tuning.start_weekday)
	var season_key: String = ClockMath.season(date.month, date.day)
	var day_text: String = ObjectLoader.get_text("ui.clock.day_label") % day_index
	var weekday_text: String = ObjectLoader.get_text(ClockMath.WEEKDAY_KEYS[wd])
	var month_text: String = ObjectLoader.get_text(ClockMath.MONTH_KEYS[date.month - 1])
	var season_text: String = ObjectLoader.get_text(season_key)
	_date_label.text = "%s · %s · %s %d · %s" % [day_text, weekday_text, month_text, date.day, season_text]
	_time_label.text = ClockMath.format_hhmm(minute_of_day)
	_speed_label.text = _speed_text(speed_index, paused)
	_pause_button.text = ObjectLoader.get_text("ui.clock.resume") if paused else ObjectLoader.get_text("ui.clock.pause")

## Maps a speed_index/paused pair to its display text.
func _speed_text(speed_index: int, paused: bool) -> String:
	if paused:
		return ObjectLoader.get_text("ui.clock.speed_paused")
	var keys: Dictionary = {1: "ui.clock.speed_1x", 2: "ui.clock.speed_2x", 3: "ui.clock.speed_4x"}
	return ObjectLoader.get_text(keys.get(speed_index, "ui.clock.speed_1x"))
