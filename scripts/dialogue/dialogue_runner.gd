class_name DialogueRunnerAutoload
extends Node
## Autoload (registered as "DialogueRunner", after ConditionEvaluator/
## EffectRunner/GameState/GameClock in project.godot [autoload]). Holds the
## current dialogue's node/choice state; node math stays in DialogueLogic
## (pure, injected matcher, same pattern as ScheduleResolver). Locks the
## player's movement and pauses GameClock while open (Decision 2); `cancel`
## exits at any node, not just an `end: true` one (Decision 3). Emits
## EventBus signals only — no direct UI references.

## True while a dialogue is open (start() to end()).
var is_open: bool = false

var _dialogue_id: String = ""
var _speaker_id: String = ""
var _nodes: Dictionary = {}
var _current_node_id: String = ""
## Choices visible for the currently-shown node (after `requires` filtering); choose(i) indexes into this.
var _visible_choices: Array = []
## `next` node id for the currently-shown node, when it has no choices (a "continue" node).
var _pending_next: String = ""
## Whether the currently-shown no-choices node ends the dialogue on continue.
var _pending_end: bool = false
var _was_paused: bool = false

func _ready() -> void:
	get_node("/root/EventBus").npc_talk_requested.connect(_on_npc_talk_requested)

func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("cancel"):
		end()
		get_viewport().set_input_as_handled()

## Handler for EventBus.npc_talk_requested: starts "<npc_id>_intro" (Decision 1's
## naming convention), ignored if a dialogue is already open.
func _on_npc_talk_requested(npc_id: String) -> void:
	if is_open:
		return
	start("%s_intro" % npc_id)

## Starts dialogue_id at its `start` node: locks player input, pauses GameClock,
## and shows the first resolved node. No-ops (push_error) for an unknown dialogue_id.
func start(dialogue_id: String) -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("dialogue", dialogue_id)
	if data.is_empty():
		push_error("[DialogueRunner] unknown dialogue '%s'" % dialogue_id)
		return
	_dialogue_id = dialogue_id
	_speaker_id = String(data.get("speaker", ""))
	_nodes = data.get("nodes", {})
	is_open = true
	_lock_world()
	get_node("/root/EventBus").dialogue_started.emit(dialogue_id)
	_show_node(String(data.get("start", "")))

## Runs choice `index`'s effects (EffectRunner), then advances to its `next` node
## or ends the dialogue if it's an `end: true` choice. No-op if index is out of range.
## Also emits EventBus.quest_choice_made when the choice has a `choice_id`
## field (data_templates.md section 7, Decision 2 docs/wiki/plans/step-13.md),
## so quest `choice` objectives can react to it.
func choose(index: int) -> void:
	if not is_open or index < 0 or index >= _visible_choices.size():
		return
	var choice: Dictionary = _visible_choices[index]
	get_node("/root/EffectRunner").run(choice.get("effects", []))
	get_node("/root/EventBus").dialogue_choice_made.emit(index)
	var choice_id: String = String(choice.get("choice_id", ""))
	if not choice_id.is_empty():
		get_node("/root/EventBus").quest_choice_made.emit(choice_id)
	if bool(choice.get("end", false)):
		end()
		return
	_show_node(String(choice.get("next", "")))

## Advances a no-choices ("continue") node to its `next` node, or ends the dialogue
## if it was an end node. No-op if the current node actually has choices.
func continue_dialogue() -> void:
	if not is_open or not _visible_choices.is_empty():
		return
	if _pending_end:
		end()
		return
	_show_node(_pending_next)

## Closes the dialogue from any node (Decision 3): unlocks player input, restores
## GameClock's previous pause state, and emits dialogue_ended. No-op if not open.
func end() -> void:
	if not is_open:
		return
	is_open = false
	_unlock_world()
	var dialogue_id: String = _dialogue_id
	_dialogue_id = ""
	_speaker_id = ""
	_nodes = {}
	_current_node_id = ""
	_visible_choices = []
	_pending_next = ""
	_pending_end = false
	get_node("/root/EventBus").dialogue_ended.emit(dialogue_id)

## Resolves node_id via DialogueLogic and emits dialogue_line_shown with its resolved
## text and choice strings; ends immediately if node_id is unknown or resolves to
## nothing at all (DialogueLogic's "no matching variant" end case).
func _show_node(node_id: String) -> void:
	if node_id.is_empty() or not _nodes.has(node_id):
		end()
		return
	_current_node_id = node_id
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	var result: Dictionary = DialogueLogic.resolve_node(_nodes[node_id], matcher)
	var choices: Array = result.get("choices", [])
	if choices.is_empty() and bool(result.get("end", false)) and String(result.get("text_key", "")).is_empty():
		end()
		return
	_visible_choices = DialogueLogic.visible_choices(choices, matcher)
	_pending_next = String(result.get("next", ""))
	_pending_end = bool(result.get("end", false))
	var texts: Dictionary = get_node("/root/DataRegistry").get_entry("text", "en")
	var text: String = DialogueLogic.resolve_text(String(result.get("text_key", "")), String(result.get("text", "")), texts)
	var choice_strings: Array = []
	for choice_variant in _visible_choices:
		var choice: Dictionary = choice_variant
		var base_text: String = DialogueLogic.resolve_text(String(choice.get("text_key", "")), String(choice.get("text", "")), texts)
		var tag: String = _check_tag_for_choice(choice)
		choice_strings.append(tag + base_text if not tag.is_empty() else base_text)
	var node_speaker: String = String(result.get("speaker", ""))
	var effective_speaker: String = node_speaker if not node_speaker.is_empty() else _speaker_id
	get_node("/root/EventBus").dialogue_line_shown.emit(effective_speaker, text, choice_strings)

## Locks the player's movement (group "player") and pauses GameClock, remembering
## its previous pause state so end() can restore it rather than force-unpausing.
func _lock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", true)
	var game_clock: Node = get_node("/root/GameClock")
	_was_paused = bool(game_clock.get("paused"))
	game_clock.set("paused", true)

## Reverses _lock_world(): unlocks the player and restores GameClock's prior pause state.
func _unlock_world() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		player.set("input_locked", false)
	get_node("/root/GameClock").set("paused", _was_paused)

## Builds "[SkillName Difficulty] (Label) " prefix for a choice that has a check
## condition in its requires block. Returns "" if no check is found.
func _check_tag_for_choice(choice: Dictionary) -> String:
	var check: Dictionary = _find_check_in_requires(choice.get("requires"))
	if check.is_empty():
		return ""
	var skill_id: String = String(check.get("skill", ""))
	var stat_id: String = String(check.get("stat", ""))
	var difficulty: int = int(check.get("difficulty", 0))
	var display_name: String = ""
	if not skill_id.is_empty():
		var skills_data: Dictionary = get_node("/root/DataRegistry").get_entry("skills", "skills")
		for skill_def_variant in (skills_data.get("skills", []) as Array):
			var skill_def: Dictionary = skill_def_variant
			if String(skill_def.get("id", "")) == skill_id:
				display_name = ObjectLoader.get_text(String(skill_def.get("name_key", skill_id)))
	elif not stat_id.is_empty():
		display_name = ObjectLoader.get_text("stat.%s" % stat_id)
	if display_name.is_empty():
		return ""
	var state: Node = get_node("/root/GameState")
	var skill_level: int = int((state.skills.get(skill_id, {"level": 0}) as Dictionary).get("level", 0)) if not skill_id.is_empty() else 0
	var stat_val: int = state.get_stat(stat_id) if not stat_id.is_empty() else 0
	var score: int = SkillMath.check_score(skill_level, stat_val, 0)
	var chance: float = SkillMath.check_chance(score, difficulty)
	var label_text: String = SkillMath.check_label(chance)
	return "[%s %d] (%s) " % [display_name, difficulty, label_text]

## Recursively searches a requires block for the first check Dictionary.
## Returns {} if none found.
func _find_check_in_requires(requires: Variant) -> Dictionary:
	if requires == null:
		return {}
	if requires is Dictionary:
		var d: Dictionary = requires as Dictionary
		if d.has("check"):
			return d["check"] as Dictionary
		for key_variant in d.keys():
			var key: String = String(key_variant)
			if key == "all" or key == "any" or key == "not":
				var found: Dictionary = _find_check_in_requires(d[key])
				if not found.is_empty():
					return found
	if requires is Array:
		for entry_variant in (requires as Array):
			var found: Dictionary = _find_check_in_requires(entry_variant)
			if not found.is_empty():
				return found
	return {}
