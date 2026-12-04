class_name EventRunnerAutoload
extends Node
## Autoload (registered after QuestRunner/NpcLifecycle in project.godot
## [autoload]). Owns scripted "hub" events (data/events/<id>.json,
## data_templates.md section 13; systems/scripted-events.md): once an event's
## `trigger` passes, convenes its participants (force-activating each one's
## own "<event_id>_convene" schedule_overrides entry) and starts a dialogue
## with the same id as the event at `location`/`time`; on that dialogue's
## end, resolves the first matching outcome's effects exactly once. Pure
## math lives in EventLogic. GameState only stores the raw events_fired data
## (scripts/core/game_state.gd); this autoload is the single place that
## writes to it.

## Id of the scripted event currently awaiting its dialogue's dialogue_ended
## (""), so _on_dialogue_ended only resolves the event it actually started.
var _pending_event_id: String = ""

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	event_bus.minute_changed.connect(_on_minute_changed)
	event_bus.day_changed.connect(_on_day_changed)
	event_bus.dialogue_ended.connect(_on_dialogue_ended)
	event_bus.play_event_requested.connect(play_event)

## Handler for EventBus.minute_changed: starts the first unfired event whose
## trigger passes and whose declared convene time matches the current minute.
func _on_minute_changed(total_minutes: int) -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	for event_id_variant in registry.get_ids("events"):
		var event_id: String = String(event_id_variant)
		if state_node.events_fired.has(event_id):
			continue
		var event: Dictionary = registry.get_entry("events", event_id)
		if not EventLogic.trigger_passes(event, matcher):
			continue
		if not EventLogic.is_convene_time(event, total_minutes):
			continue
		play_event(event_id)

## Handler for EventBus.day_changed: every event's trigger/convene-time is
## already re-checked each minute by _on_minute_changed, so a new day needs
## no extra sweep of its own; kept as an explicit no-op per the plan rather
## than silently relying on minute_changed alone.
func _on_day_changed(_day_index: int) -> void:
	pass

## `play_event` effect (data_templates.md section 2): convenes event_id's
## participants and starts its dialogue (same id as the event), marking it
## fired so it can never fire twice. No-op (warns) for an unknown event id or
## one already fired.
func play_event(event_id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	if state_node.events_fired.has(event_id):
		return
	var registry: Node = get_node("/root/DataRegistry")
	var event: Dictionary = registry.get_entry("events", event_id)
	if event.is_empty():
		push_warning("[EventRunner] play_event: unknown event '%s'" % event_id)
		return
	state_node.events_fired.append(event_id)
	get_node("/root/EventBus").scripted_event_started.emit(event_id)
	for participant_variant in event.get("participants", []):
		_convene_participant(String(participant_variant), event_id)
	_pending_event_id = event_id
	get_node("/root/DialogueRunner").start(event_id)

## Force-activates participant_id's "<event_id>_convene" schedule_overrides
## entry (authored on each participant's own NPC file) via EffectRunner's
## add_schedule_override, so NpcDirector moves them to the event's location
## ahead of the dialogue (warns, never errors, if that NPC has no such override).
func _convene_participant(participant_id: String, event_id: String) -> void:
	get_node("/root/EffectRunner").run_one({
		"add_schedule_override": {"npc": participant_id, "override_id": "%s_convene" % event_id},
	})

## Handler for EventBus.dialogue_ended: if it's the pending scripted event's
## own dialogue, picks the first matching outcome (EventLogic.pick_outcome),
## runs its effects, sets the shared "<event_id>_done" flag, and emits
## scripted_event_resolved. No-op for any other dialogue ending.
func _on_dialogue_ended(dialogue_id: String) -> void:
	if _pending_event_id.is_empty() or dialogue_id != _pending_event_id:
		return
	var event_id: String = _pending_event_id
	_pending_event_id = ""
	var event: Dictionary = get_node("/root/DataRegistry").get_entry("events", event_id)
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	var outcome: Dictionary = EventLogic.pick_outcome(event.get("outcomes", []), matcher)
	get_node("/root/EffectRunner").run(outcome.get("effects", []))
	get_node("/root/GameState").set_flag("%s_done" % event_id)
	get_node("/root/EventBus").scripted_event_resolved.emit(event_id, String(outcome.get("id", "")))
