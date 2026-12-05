class_name LabStatsTab
extends Control
## Stats/Skills tab for the Mechanics Lab (Step 21a). Provides controls to:
## - Set any stat by id+value (SpinBox 1–10).
## - Set a skill's level via proper progression (grants GP, triggers perk popup).
## - Reset a skill to level 0.
## - Add XP to a skill (shows breakdown panel).
## - Preview a check: difficulty → score, chance %, label.
## - Toggle mentor_unlocked per skill.
## - Apply a starting trait to recompute all stats.

var _stat_option: OptionButton
var _stat_spinbox: SpinBox
var _skill_option: OptionButton
var _skill_level_spinbox: SpinBox
var _current_skill_label: Label
var _add_xp_spinbox: SpinBox
var _breakdown_label: Label
var _difficulty_spinbox: SpinBox
var _check_result_label: Label
var _trait_option: OptionButton
var _stat_ids: Array[String] = []
var _skill_ids: Array[String] = []
var _trait_ids: Array[String] = ["masipag", "palakaibigan", "matalino", "matapang"]

func _ready() -> void:
	_load_ids()
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)
	_build_stat_section(vbox)
	_build_skill_section(vbox)
	_build_xp_section(vbox)
	_build_check_section(vbox)
	_build_trait_section(vbox)

## Loads stat and skill ids from DataRegistry.
func _load_ids() -> void:
	var registry: Node = get_node_or_null("/root/DataRegistry")
	if registry == null:
		return
	var stats_data: Dictionary = registry.get_entry("stats", "stats")
	for stat_def_variant in (stats_data.get("stats", []) as Array):
		var stat_def: Dictionary = stat_def_variant
		var sid: String = String(stat_def.get("id", ""))
		if not sid.is_empty():
			_stat_ids.append(sid)
	var skills_data: Dictionary = registry.get_entry("skills", "skills")
	for skill_def_variant in (skills_data.get("skills", []) as Array):
		var skill_def: Dictionary = skill_def_variant
		var skid: String = String(skill_def.get("id", ""))
		if not skid.is_empty():
			_skill_ids.append(skid)

## Builds the stat row: OptionButton (stat) + SpinBox (1–10) + "Set Stat" button.
func _build_stat_section(parent: VBoxContainer) -> void:
	var label: Label = Label.new()
	label.text = ObjectLoader.get_text("lab.stats.stat_label")
	parent.add_child(label)
	var hbox: HBoxContainer = HBoxContainer.new()
	_stat_option = OptionButton.new()
	_stat_option.focus_mode = Control.FOCUS_ALL
	for sid in _stat_ids:
		_stat_option.add_item(sid)
	_stat_spinbox = SpinBox.new()
	_stat_spinbox.min_value = 1.0
	_stat_spinbox.max_value = 10.0
	_stat_spinbox.step = 1.0
	_stat_spinbox.value = 2.0
	_stat_spinbox.focus_mode = Control.FOCUS_ALL
	var btn: Button = Button.new()
	btn.text = ObjectLoader.get_text("lab.stats.set_stat")
	btn.focus_mode = Control.FOCUS_ALL
	btn.pressed.connect(_on_set_stat)
	hbox.add_child(_stat_option)
	hbox.add_child(_stat_spinbox)
	hbox.add_child(btn)
	parent.add_child(hbox)

## Builds the skill row: selector, read-only current level/XP, target SpinBox,
## Set Level, Reset Skill, and mentor toggle buttons.
func _build_skill_section(parent: VBoxContainer) -> void:
	var label: Label = Label.new()
	label.text = ObjectLoader.get_text("lab.stats.skill_label")
	parent.add_child(label)
	_skill_option = OptionButton.new()
	_skill_option.focus_mode = Control.FOCUS_ALL
	for skid in _skill_ids:
		_skill_option.add_item(skid)
	_skill_option.item_selected.connect(_on_skill_selected)
	parent.add_child(_skill_option)
	_current_skill_label = Label.new()
	_current_skill_label.text = ""
	parent.add_child(_current_skill_label)
	var hbox: HBoxContainer = HBoxContainer.new()
	var lvl_lbl: Label = Label.new()
	lvl_lbl.text = ObjectLoader.get_text("lab.stats.level_label")
	_skill_level_spinbox = SpinBox.new()
	_skill_level_spinbox.min_value = 0.0
	_skill_level_spinbox.max_value = 10.0
	_skill_level_spinbox.step = 1.0
	_skill_level_spinbox.focus_mode = Control.FOCUS_ALL
	var set_lvl_btn: Button = Button.new()
	set_lvl_btn.text = ObjectLoader.get_text("lab.stats.set_level")
	set_lvl_btn.focus_mode = Control.FOCUS_ALL
	set_lvl_btn.pressed.connect(_on_set_level)
	var reset_btn: Button = Button.new()
	reset_btn.text = ObjectLoader.get_text("lab.stats.reset_skill")
	reset_btn.focus_mode = Control.FOCUS_ALL
	reset_btn.pressed.connect(_on_reset_skill)
	var mentor_btn: Button = Button.new()
	mentor_btn.text = ObjectLoader.get_text("lab.stats.mentor_toggle")
	mentor_btn.focus_mode = Control.FOCUS_ALL
	mentor_btn.pressed.connect(_on_toggle_mentor)
	hbox.add_child(lvl_lbl)
	hbox.add_child(_skill_level_spinbox)
	hbox.add_child(set_lvl_btn)
	hbox.add_child(reset_btn)
	hbox.add_child(mentor_btn)
	parent.add_child(hbox)

## Builds the Add XP row: SpinBox + "Add XP" button + breakdown label.
func _build_xp_section(parent: VBoxContainer) -> void:
	_breakdown_label = Label.new()
	_breakdown_label.text = ""
	_breakdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hbox: HBoxContainer = HBoxContainer.new()
	_add_xp_spinbox = SpinBox.new()
	_add_xp_spinbox.min_value = 0.0
	_add_xp_spinbox.max_value = 1000.0
	_add_xp_spinbox.step = 1.0
	_add_xp_spinbox.value = 10.0
	_add_xp_spinbox.focus_mode = Control.FOCUS_ALL
	var add_btn: Button = Button.new()
	add_btn.text = ObjectLoader.get_text("lab.stats.add_xp")
	add_btn.focus_mode = Control.FOCUS_ALL
	add_btn.pressed.connect(_on_add_xp)
	hbox.add_child(_add_xp_spinbox)
	hbox.add_child(add_btn)
	parent.add_child(hbox)
	parent.add_child(_breakdown_label)

## Builds the check preview row: difficulty SpinBox + "Preview Check" button + result label.
func _build_check_section(parent: VBoxContainer) -> void:
	_check_result_label = Label.new()
	_check_result_label.text = ""
	var hbox: HBoxContainer = HBoxContainer.new()
	var diff_lbl: Label = Label.new()
	diff_lbl.text = ObjectLoader.get_text("lab.stats.difficulty_label")
	_difficulty_spinbox = SpinBox.new()
	_difficulty_spinbox.min_value = 0.0
	_difficulty_spinbox.max_value = 20.0
	_difficulty_spinbox.step = 1.0
	_difficulty_spinbox.value = 4.0
	_difficulty_spinbox.focus_mode = Control.FOCUS_ALL
	var preview_btn: Button = Button.new()
	preview_btn.text = ObjectLoader.get_text("lab.stats.preview_check")
	preview_btn.focus_mode = Control.FOCUS_ALL
	preview_btn.pressed.connect(_on_preview_check)
	hbox.add_child(diff_lbl)
	hbox.add_child(_difficulty_spinbox)
	hbox.add_child(preview_btn)
	parent.add_child(hbox)
	parent.add_child(_check_result_label)

## Builds the starting trait row: OptionButton + "Apply Trait" button.
func _build_trait_section(parent: VBoxContainer) -> void:
	var label: Label = Label.new()
	label.text = ObjectLoader.get_text("lab.stats.trait_label")
	parent.add_child(label)
	var hbox: HBoxContainer = HBoxContainer.new()
	_trait_option = OptionButton.new()
	_trait_option.focus_mode = Control.FOCUS_ALL
	for tid in _trait_ids:
		_trait_option.add_item(tid)
	var apply_btn: Button = Button.new()
	apply_btn.text = ObjectLoader.get_text("lab.stats.apply_trait")
	apply_btn.focus_mode = Control.FOCUS_ALL
	apply_btn.pressed.connect(_on_apply_trait)
	hbox.add_child(_trait_option)
	hbox.add_child(apply_btn)
	parent.add_child(hbox)

## Updates the read-only current level/XP label for the selected skill.
func _refresh_current_skill_label() -> void:
	if _current_skill_label == null or _skill_option == null or _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	var state: Node = get_node_or_null("/root/GameState")
	if state == null:
		return
	var entry: Dictionary = (state.skills.get(skill_id, {"level": 0, "xp": 0.0}) as Dictionary)
	var lvl: int = int(entry.get("level", 0))
	var xp: float = float(entry.get("xp", 0.0))
	_current_skill_label.text = ObjectLoader.get_text("lab.stats.current_skill") % [lvl, xp]

func _on_skill_selected(_index: int) -> void:
	_refresh_current_skill_label()

func _on_set_stat() -> void:
	if _stat_option.get_item_count() == 0:
		return
	var stat_id: String = _stat_option.get_item_text(_stat_option.selected)
	get_node("/root/GameState").set_stat(stat_id, int(_stat_spinbox.value))

## Sets the selected skill to the target level via proper progression (GP
## milestones, perk choices, mentor cap), then refreshes the display.
func _on_set_level() -> void:
	if _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	var target: int = int(_skill_level_spinbox.value)
	get_node("/root/GameState").set_skill_level(skill_id, target)
	_refresh_current_skill_label()

## Resets the selected skill to level 0 / 0 XP directly (bypasses progression).
func _on_reset_skill() -> void:
	if _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	get_node("/root/GameState").skills[skill_id] = {"level": 0, "xp": 0.0}
	_refresh_current_skill_label()

func _on_toggle_mentor() -> void:
	if _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	var state: Node = get_node("/root/GameState")
	var current: bool = bool(state.mentor_unlocked.get(skill_id, false))
	state.mentor_unlocked[skill_id] = not current

func _on_add_xp() -> void:
	if _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	var base_xp: float = _add_xp_spinbox.value
	var state: Node = get_node("/root/GameState")
	# Compute breakdown preview before the XP is applied.
	var registry: Node = get_node("/root/DataRegistry")
	var skills_data: Dictionary = registry.get_entry("skills", "skills")
	var linked_stat: String = ""
	for skill_def_variant in (skills_data.get("skills", []) as Array):
		var skill_def: Dictionary = skill_def_variant
		if String(skill_def.get("id", "")) == skill_id:
			linked_stat = String(skill_def.get("linked_stat", ""))
	var linked_val: int = state.get_stat(linked_stat) if not linked_stat.is_empty() else 2
	var talino: int = state.get_stat("talino")
	var day_count: int = int(state.daily_action_counters.get(skill_id, 0))
	var stat_mult: float = 1.0 + 0.05 * maxf(0.0, float(linked_val) - 3.0)
	var talino_mult: float = float(talino) * SkillMath.TALINO_BONUS_PER_POINT
	var dim_mult: float = 1.0 if day_count < SkillMath.FULL_VALUE_ACTIONS else SkillMath.REDUCED_MULTIPLIER
	var final_xp: float = SkillMath.xp_gain(base_xp, linked_val, talino, day_count)
	_breakdown_label.text = ObjectLoader.get_text("lab.stats.breakdown") % [
		base_xp, (stat_mult - 1.0) * base_xp, talino_mult * base_xp, dim_mult, final_xp
	]
	state.add_skill_xp(skill_id, base_xp)
	_refresh_current_skill_label()

func _on_preview_check() -> void:
	if _skill_option.get_item_count() == 0:
		return
	var skill_id: String = _skill_option.get_item_text(_skill_option.selected)
	var state: Node = get_node("/root/GameState")
	var skill_level: int = int((state.skills.get(skill_id, {"level": 0}) as Dictionary).get("level", 0))
	# Use first stat in the stat list for preview (or zero if no stats set).
	var stat_id: String = ""
	if _stat_option.get_item_count() > 0:
		stat_id = _stat_option.get_item_text(_stat_option.selected)
	var stat_val: int = state.get_stat(stat_id) if not stat_id.is_empty() else 0
	var score: int = SkillMath.check_score(skill_level, stat_val, 0)
	var difficulty: int = int(_difficulty_spinbox.value)
	var chance: float = SkillMath.check_chance(score, difficulty)
	var label_text: String = SkillMath.check_label(chance)
	_check_result_label.text = ObjectLoader.get_text("lab.stats.check_result") % [
		score, chance * 100.0, label_text
	]

func _on_apply_trait() -> void:
	if _trait_option.get_item_count() == 0:
		return
	var trait_id: String = _trait_option.get_item_text(_trait_option.selected)
	var new_stats: Dictionary = StatMath.apply_creation(trait_id, {})
	var state: Node = get_node("/root/GameState")
	for stat_id_variant in new_stats.keys():
		state.set_stat(String(stat_id_variant), int(new_stats[stat_id_variant]))
