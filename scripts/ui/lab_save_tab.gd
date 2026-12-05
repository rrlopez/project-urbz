class_name LabSaveTab
extends Control
## Save tab for the Mechanics Lab. Snapshot/reload (using lab slot 99),
## and labels showing current save version and last migration result.

## Dedicated lab save slot, distinct from manual (1-3) and autosave (100).
const LAB_SLOT: int = 99

var _version_label: Label
var _migration_label: Label
var _last_from_version: int = -1

func _ready() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vbox)

	var snapshot_btn: Button = Button.new()
	snapshot_btn.text = ObjectLoader.get_text("lab.save.snapshot")
	snapshot_btn.focus_mode = Control.FOCUS_ALL
	snapshot_btn.pressed.connect(_on_snapshot)
	vbox.add_child(snapshot_btn)

	var reload_btn: Button = Button.new()
	reload_btn.text = ObjectLoader.get_text("lab.save.reload")
	reload_btn.focus_mode = Control.FOCUS_ALL
	reload_btn.pressed.connect(_on_reload)
	vbox.add_child(reload_btn)

	_version_label = Label.new()
	vbox.add_child(_version_label)
	_migration_label = Label.new()
	vbox.add_child(_migration_label)
	_refresh_labels()

## Saves current state to the lab slot and refreshes labels.
func _on_snapshot() -> void:
	get_node("/root/SaveManager").save_slot(LAB_SLOT)
	_refresh_labels()

## Loads the lab slot if it exists; updates migration label with version delta.
func _on_reload() -> void:
	var save_manager: Node = get_node("/root/SaveManager")
	if not save_manager.has_slot(LAB_SLOT):
		_migration_label.text = ObjectLoader.get_text("lab.save.no_slot")
		return
	_last_from_version = _read_slot_version()
	save_manager.load_slot(LAB_SLOT)
	_refresh_labels()

## Reads version field from the lab slot file without loading state.
func _read_slot_version() -> int:
	var path: String = "user://save_slot_%d.json" % LAB_SLOT
	if not FileAccess.file_exists(path):
		return -1
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return int((parsed as Dictionary).get("version", 1))
	return -1

func _refresh_labels() -> void:
	_version_label.text = ObjectLoader.get_text("lab.save.version_label") % SaveLogic.CURRENT_VERSION
	if _last_from_version > 0 and _last_from_version < SaveLogic.CURRENT_VERSION:
		_migration_label.text = ObjectLoader.get_text("lab.save.migrated_label") % _last_from_version
	else:
		_migration_label.text = ObjectLoader.get_text("lab.save.no_migration")
