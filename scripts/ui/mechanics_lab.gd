class_name MechanicsLab
extends CanvasLayer
## Debug-only Mechanics Lab overlay (F4). Only active in debug builds; _ready()
## removes the node immediately in release. Tabbed UI; every control FOCUS_ALL.

@onready var _tab_container: TabContainer = $Panel/Scroll/VBox/TabContainer
@onready var _log_label: RichTextLabel = $Panel/Scroll/VBox/LogPanel/LogLabel
@onready var _runner: Node = $LabScenarioRunner

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	visible = false
	_apply_dark_panel($Panel)
	$Panel/Scroll/VBox/Title.text = ObjectLoader.get_text("lab.title")
	$Panel/Scroll/VBox/RunScenariosButton.text = ObjectLoader.get_text("lab.scenario.run_all")
	$Panel/Scroll/VBox/RunScenariosButton.pressed.connect(_on_run_scenarios)
	_setup_tab_titles()

## Applies a dark opaque StyleBoxFlat to a Panel node.
func _apply_dark_panel(panel: Panel) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.10, 0.93)
	panel.add_theme_stylebox_override("panel", style)

## Writes the tab titles from text data after the scene tree is ready.
func _setup_tab_titles() -> void:
	var titles: Array[String] = [
		ObjectLoader.get_text("lab.tab.economy"),
		ObjectLoader.get_text("lab.tab.people"),
		ObjectLoader.get_text("lab.tab.build"),
		ObjectLoader.get_text("lab.tab.activities"),
		ObjectLoader.get_text("lab.tab.needs_clock"),
		ObjectLoader.get_text("lab.tab.save"),
		ObjectLoader.get_text("lab.tab.stats_skills"),
	]
	for i in range(min(titles.size(), _tab_container.get_tab_count())):
		_tab_container.set_tab_title(i, titles[i])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_lab_toggle"):
		visible = not visible
		if visible:
			_tab_container.grab_focus()

## Appends a line to the log panel; called by LabScenarioRunner and tab scripts.
func log_line(text: String) -> void:
	_log_label.append_text(text + "\n")

func _on_run_scenarios() -> void:
	_runner.call("run_all", self)
