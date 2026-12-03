class_name NeedsHud
extends CanvasLayer
## Top-left HUD: one labeled ProgressBar row per need (built from Needs.need_ids()),
## updated via EventBus.need_changed. A critical need turns its bar red and blinks
## its label (D4). Display only, not focusable.

@export var tuning: NeedsTuning

## need_id -> {"label": Label, "bar": ProgressBar}
var _rows: Dictionary = {}
## need_id -> bool, cached so _process only blinks the needs that are critical.
var _critical: Dictionary = {}
var _blink_elapsed: float = 0.0

func _ready() -> void:
	if tuning == null:
		tuning = load("res://resources/needs_tuning.tres") as NeedsTuning
	var needs_autoload: Node = get_node("/root/Needs")
	_build_rows(needs_autoload)
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.need_changed.connect(_on_need_changed)
	event_bus.need_critical_changed.connect(_on_need_critical_changed)

## Blinks the label of every currently-critical need at tuning.critical_blink_period.
func _process(delta: float) -> void:
	if _critical.is_empty():
		return
	_blink_elapsed += delta
	var period: float = tuning.critical_blink_period
	var label_visible: bool = fmod(_blink_elapsed, period * 2.0) < period
	for need_id in _critical.keys():
		if _critical[need_id]:
			(_rows[need_id]["label"] as Label).visible = label_visible

## Builds one Label+ProgressBar row per need id, in needs.json order.
func _build_rows(needs_autoload: Node) -> void:
	var container: VBoxContainer = $Panel/VBox
	for need_id in needs_autoload.need_ids():
		var row: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = ObjectLoader.get_text("need.%s" % need_id)
		label.custom_minimum_size = Vector2(90, 0)
		var bar: ProgressBar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = needs_autoload.get_value(need_id)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(140, 0)
		row.add_child(label)
		row.add_child(bar)
		container.add_child(row)
		_rows[need_id] = {"label": label, "bar": bar}
		var is_critical: bool = needs_autoload.is_critical(need_id)
		_critical[need_id] = is_critical
		_update_critical_style(need_id, is_critical)

## Handler for EventBus.need_changed; refreshes the matching bar's value.
func _on_need_changed(need_id: String, value: float) -> void:
	if _rows.has(need_id):
		(_rows[need_id]["bar"] as ProgressBar).value = value

## Handler for EventBus.need_critical_changed; toggles red/blink styling.
func _on_need_critical_changed(need_id: String, is_critical: bool) -> void:
	if not _rows.has(need_id):
		return
	_critical[need_id] = is_critical
	_update_critical_style(need_id, is_critical)

## Applies/clears the critical visual (red bar; label blink handled in _process).
func _update_critical_style(need_id: String, is_critical: bool) -> void:
	var row: Dictionary = _rows[need_id]
	var bar: ProgressBar = row["bar"]
	var label: Label = row["label"]
	bar.modulate = Color.RED if is_critical else Color.WHITE
	if not is_critical:
		label.visible = true
