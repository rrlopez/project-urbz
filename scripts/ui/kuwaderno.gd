class_name KuwadernoPanel
extends CanvasLayer
## Tita Nena's notebook (kuwaderno.md): Debts/Promises/Clues/People/Quests
## tabs over GameState's debts/promises/clues/factions/quest state. Toggled by
## the `notebook` action
## (K/Tab/Y); `cancel` also closes it. Does not open while a dialogue is open
## (DialogueRunner.is_open). Locks player input and pauses GameClock while
## open, restoring the prior pause state on close — same pattern as
## DialogueRunner (Decision 2). Tabs switch via `tab_previous`/`tab_next`
## (Q/R, LB/RB) in addition to TabContainer's own mouse handling. Rebuilds its
## rows on every GameState change signal, whether or not it is currently open.

@onready var _tabs: TabContainer = $Panel/TabContainer
@onready var _debts_box: VBoxContainer = $Panel/TabContainer/DebtsTab/VBox
@onready var _promises_box: VBoxContainer = $Panel/TabContainer/PromisesTab/VBox
@onready var _clue_board: ClueBoard = $Panel/TabContainer/CluesTab/ClueBoard
@onready var _people_box: VBoxContainer = $Panel/TabContainer/PeopleTab/VBox
@onready var _quests_box: VBoxContainer = $Panel/TabContainer/QuestsTab/VBox
@onready var _sarili_box: VBoxContainer = $Panel/TabContainer/SariTab/VBox

var _is_open: bool = false
var _was_paused: bool = false

func _ready() -> void:
	visible = false
	_tabs.set_tab_title(0, ObjectLoader.get_text("kuwaderno.tab.debts"))
	_tabs.set_tab_title(1, ObjectLoader.get_text("kuwaderno.tab.promises"))
	_tabs.set_tab_title(2, ObjectLoader.get_text("kuwaderno.tab.clues"))
	_tabs.set_tab_title(3, ObjectLoader.get_text("kuwaderno.tab.people"))
	_tabs.set_tab_title(4, ObjectLoader.get_text("kuwaderno.tab.quests"))
	_tabs.set_tab_title(5, ObjectLoader.get_text("kuwaderno.tab.sarili"))
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.debt_added.connect(_on_data_changed)
	event_bus.promise_changed.connect(_on_data_changed)
	event_bus.clue_added.connect(_on_data_changed)
	event_bus.faction_changed.connect(_on_data_changed)
	event_bus.quest_state_changed.connect(_on_data_changed)
	event_bus.quest_objective_completed.connect(_on_data_changed)
	event_bus.quest_timer_expired.connect(_on_data_changed)
	event_bus.stat_changed.connect(_on_data_changed)
	event_bus.growth_points_changed.connect(_on_data_changed)
	event_bus.skill_xp_gained.connect(_on_data_changed)
	event_bus.skill_level_up.connect(_on_data_changed)
	_rebuild_all()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("notebook"):
		_toggle()
		get_viewport().set_input_as_handled()
		return
	if not _is_open:
		return
	if event.is_action_pressed("cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tab_previous"):
		_tabs.current_tab = (_tabs.current_tab - 1 + _tabs.get_tab_count()) % _tabs.get_tab_count()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tab_next"):
		_tabs.current_tab = (_tabs.current_tab + 1) % _tabs.get_tab_count()
		get_viewport().set_input_as_handled()

## Handler for any GameState change signal: refreshes every tab's rows, whether
## or not the panel is currently visible (so it is up to date the next time it opens).
func _on_data_changed(_a: Variant = null, _b: Variant = null) -> void:
	_rebuild_all()

func _toggle() -> void:
	if _is_open:
		_close()
	else:
		_open()

## Opens the panel (no-op while a dialogue is open, or until the intro's
## discovery beat sets the "kuwaderno_found" flag gate, Step 20 Decision):
## locks player input, pauses GameClock (remembering its prior state),
## rebuilds every tab, and emits EventBus.kuwaderno_opened.
func _open() -> void:
	if bool(get_node("/root/DialogueRunner").get("is_open")):
		return
	if not get_node("/root/GameState").has_flag("kuwaderno_found"):
		return
	_is_open = true
	visible = true
	_lock_world()
	_rebuild_all()
	get_node("/root/EventBus").kuwaderno_opened.emit()

## Closes the panel: unlocks player input, restores GameClock's prior pause
## state, and emits EventBus.kuwaderno_closed. No-op if not open.
func _close() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	_unlock_world()
	get_node("/root/EventBus").kuwaderno_closed.emit()

func _lock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", true)
	var game_clock: Node = get_node("/root/GameClock")
	_was_paused = bool(game_clock.get("paused"))
	game_clock.set("paused", true)

func _unlock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", false)
	get_node("/root/GameClock").set("paused", _was_paused)

func _rebuild_all() -> void:
	var state: Node = get_node("/root/GameState")
	var texts: Dictionary = get_node("/root/DataRegistry").get_entry("text", "en")
	_rebuild_debts(state, texts)
	_rebuild_promises(state, texts)
	_rebuild_clues(state, texts)
	_rebuild_people(state, texts)
	_rebuild_quests(state, texts)
	_rebuild_sarili(state, texts)

## Rebuilds the Debts tab: one Label row per GameState.debts entry (empty-state
## placeholder when there are none).
func _rebuild_debts(state: Node, texts: Dictionary) -> void:
	_clear(_debts_box)
	if state.debts.is_empty():
		_debts_box.add_child(_make_label(String(texts.get("kuwaderno.empty", "kuwaderno.empty"))))
		return
	for debt_variant in state.debts:
		var debt: Dictionary = debt_variant
		var npc_name: String = _npc_display_name(String(debt.get("npc", "")))
		_debts_box.add_child(_make_label(KuwadernoFormat.debt_row_text(debt, npc_name, texts)))

## Rebuilds the Promises tab: one Label row per GameState.promises entry.
func _rebuild_promises(state: Node, texts: Dictionary) -> void:
	_clear(_promises_box)
	if state.promises.is_empty():
		_promises_box.add_child(_make_label(String(texts.get("kuwaderno.empty", "kuwaderno.empty"))))
		return
	for promise_variant in state.promises:
		var promise: Dictionary = promise_variant
		var npc_name: String = _npc_display_name(String(promise.get("npc", "")))
		_promises_box.add_child(_make_label(KuwadernoFormat.promise_row_text(promise, npc_name, texts)))

## Rebuilds the Clues tab's card board from GameState.clues (collection order)
## and GameState.pinned_connections.
func _rebuild_clues(state: Node, texts: Dictionary) -> void:
	var clue_ids: PackedStringArray = PackedStringArray()
	for clue_id in state.clues.keys():
		clue_ids.append(String(clue_id))
	_clue_board.rebuild(clue_ids, state.pinned_connections, texts)

## Rebuilds the People tab: one Label row per npc referenced in debts/promises
## (KuwadernoFormat.people_npc_ids, open-question 7), plus the five faction
## standings.
func _rebuild_people(state: Node, texts: Dictionary) -> void:
	_clear(_people_box)
	var npc_ids: PackedStringArray = KuwadernoFormat.people_npc_ids(state.debts, state.promises)
	if npc_ids.is_empty():
		_people_box.add_child(_make_label(String(texts.get("kuwaderno.empty", "kuwaderno.empty"))))
	for npc_id in npc_ids:
		_people_box.add_child(_make_label(_npc_display_name(String(npc_id))))
	for faction_id in GameStateAutoload.FACTION_IDS:
		var faction_name: String = String(texts.get("faction.%s" % faction_id, faction_id))
		var template: String = String(texts.get("kuwaderno.people.faction_row", "kuwaderno.people.faction_row"))
		_people_box.add_child(_make_label(template % [faction_name, state.get_faction(faction_id)]))

## Rebuilds the Quests tab: one focusable Button row per quest_node currently
## active/done/failed (locked/available nodes aren't shown — they're not
## "quests" yet from the player's perspective).
func _rebuild_quests(state: Node, texts: Dictionary) -> void:
	_clear(_quests_box)
	var registry: Node = get_node("/root/DataRegistry")
	var today: int = get_node("/root/GameClock").get_day_index()
	var shown_ids: PackedStringArray = PackedStringArray()
	for quest_id in registry.get_ids("quests"):
		var data: Dictionary = registry.get_entry("quests", String(quest_id))
		if String(data.get("type", "")) != "quest_node":
			continue
		var quest_state: String = state.get_quest_state(String(quest_id))
		if quest_state == "active" or quest_state == "done" or quest_state == "failed":
			shown_ids.append(String(quest_id))
	if shown_ids.is_empty():
		_quests_box.add_child(_make_label(String(texts.get("kuwaderno.empty", "kuwaderno.empty"))))
		return
	for quest_id in shown_ids:
		var data: Dictionary = registry.get_entry("quests", quest_id)
		var quest_state: String = state.get_quest_state(quest_id)
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.text = QuestFormat.quest_row_text(data, quest_state, state.quest_progress, state.quest_timers, today, texts)
		_quests_box.add_child(button)

## Rebuilds the Sarili tab: GP balance, stat rows with spend-GP buttons,
## and skill level rows from DataRegistry.
func _rebuild_sarili(state: Node, texts: Dictionary) -> void:
	_clear(_sarili_box)
	var gp_template: String = String(texts.get("kuwaderno.sarili.gp_balance", "GP: %d"))
	_sarili_box.add_child(_make_label(gp_template % [state.growth_points]))
	var registry: Node = get_node("/root/DataRegistry")
	var stats_list: Array[Dictionary] = []
	for _sv in (registry.get_entry("stats", "stats").get("stats", []) as Array):
		stats_list.append(_sv as Dictionary)
	for stat_def_variant in stats_list:
		var stat_def: Dictionary = stat_def_variant as Dictionary
		var stat_id: String = String(stat_def.get("id", ""))
		var stat_name: String = ObjectLoader.get_text(String(stat_def.get("name_key", "")))
		var stat_row_template: String = String(texts.get("kuwaderno.sarili.stat_row", "%s: %d"))
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_child(_make_label(stat_row_template % [stat_name, state.get_stat(stat_id)]))
		var btn: Button = Button.new()
		btn.text = String(texts.get("kuwaderno.sarili.spend_gp", "+"))
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(state.spend_growth_point.bind(stat_id))
		hbox.add_child(btn)
		_sarili_box.add_child(hbox)
	var skills_list: Array[Dictionary] = []
	for _sv in (registry.get_entry("skills", "skills").get("skills", []) as Array):
		skills_list.append(_sv as Dictionary)
	for skill_def_variant in skills_list:
		var skill_def: Dictionary = skill_def_variant as Dictionary
		var skill_id: String = String(skill_def.get("id", ""))
		var skill_name: String = ObjectLoader.get_text(String(skill_def.get("name_key", "")))
		var skill_row_template: String = String(texts.get("kuwaderno.sarili.skill_row", "%s: Lv.%d"))
		var skill_level: int = int((state.skills.get(skill_id, {"level": 0}) as Dictionary).get("level", 0))
		_sarili_box.add_child(_make_label(skill_row_template % [skill_name, skill_level]))

func _npc_display_name(npc_id: String) -> String:
	var npc_data: Dictionary = get_node("/root/DataRegistry").get_entry("npcs", npc_id)
	return String(npc_data.get("display_name", npc_id))

func _make_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	return label

func _clear(container: VBoxContainer) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.free()
