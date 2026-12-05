class_name QuestRunnerAutoload
extends Node
## Autoload (registered after GameState/ConditionEvaluator/EffectRunner in
## project.godot [autoload]). Owns quest/web state transitions
## (locked/available/active/done/failed, data_templates.md section 5) by
## listening to EventBus signals and GameClock ticks; pure math lives in
## QuestLogic. GameState only stores the raw quest_states/quest_progress/
## quest_timers data (scripts/core/game_state.gd); this autoload is the single
## place that writes to it.
##
## go_to objectives are driven by EventBus.location_entered, which nothing in
## the game currently emits (no player-location-entry trigger volumes exist
## yet); use_object objectives reference free-form object_id/action_id
## strings not backed by real data/objects entries either. Both are flagged in
## docs/wiki/open-questions.md pending real world geometry for the new
## locations (Decision 1, docs/wiki/plans/step-13.md).

## Guard against re-entrant recheck_all calls (e.g. check fail_forward effects
## running add_trust which emits trust_changed which would call recheck_all again).
var _rechecking: bool = false

func _ready() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	get_node("/root/DataRegistry").data_loaded.connect(_on_data_loaded)
	event_bus.flag_set.connect(_on_recheck_signal)
	event_bus.trust_changed.connect(_on_recheck_signal)
	event_bus.influence_changed.connect(_on_recheck_signal)
	event_bus.faction_changed.connect(_on_recheck_signal)
	event_bus.relationship_changed.connect(_on_recheck_signal)
	event_bus.npc_talk_requested.connect(_on_talk_to)
	event_bus.action_finished.connect(_on_action_finished)
	event_bus.quest_choice_made.connect(_on_choice_made)
	event_bus.location_entered.connect(_on_location_entered)
	event_bus.minute_changed.connect(_on_minute_changed)
	event_bus.day_changed.connect(_on_day_changed)

## `start_quest` effect (data_templates.md section 2): transitions id from
## locked/available straight to active, initializes its objective progress at
## index 0 (entering that objective, e.g. recording a wait_until start day),
## and starts every timer declared on it at the current day. No-op if id is
## already active/done/failed, or unknown (not a loaded quests entry).
func start_quest(id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	var current: String = state_node.get_quest_state(id)
	if current != "locked" and current != "available":
		return
	state_node.set_quest_state(id, "active")
	var node: Dictionary = get_node("/root/DataRegistry").get_entry("quests", id)
	if not state_node.quest_progress.has(id):
		state_node.quest_progress[id] = {"objective_index": 0}
	_enter_objective(id, node, int((state_node.quest_progress[id] as Dictionary).get("objective_index", 0)))
	var today: int = get_node("/root/GameClock").get_day_index()
	for timer_variant in node.get("timers", []):
		var timer: Dictionary = timer_variant
		state_node.quest_timers.append({"quest_id": id, "timer_id": String(timer.get("id", "")), "start_day": today})

## `set_quest_state` effect (data_templates.md section 2): a raw state
## override. For "done"/"failed" this also runs the node's bookkeeping
## (timer cleanup, and for "done", unlocks + the parent web's clear check) —
## it does NOT run on_complete (that only happens via natural objective
## completion in _complete_node); scripted overrides are expected to carry
## their own effects separately.
func force_state(id: String, state: String) -> void:
	get_node("/root/GameState").set_quest_state(id, state)
	if state == "failed":
		_remove_timers(id)
	elif state == "done":
		var node: Dictionary = get_node("/root/DataRegistry").get_entry("quests", id)
		if String(node.get("type", "")) == "quest_node":
			_remove_timers(id)
			_process_unlocks(node)
			_check_web_completion(id)

## Re-evaluates every loaded quest/web/side_quest's gating condition
## (`requires` for quest_node/web, `available_when` for side_quest) and
## promotes locked -> available where it now passes (data_templates.md
## section 16.5: locked -> available transition). Also re-checks every
## side_quest's `fail_state` and `ripple` entries (data_templates.md section
## 6). Called on data load and on any condition-relevant GameState signal.
## Re-entrancy is guarded by _rechecking so that check fail_forward effects
## (e.g. add_trust) don't trigger a second recheck_all while one is running.
func recheck_all() -> void:
	if _rechecking:
		return
	_rechecking = true
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	for id_variant in registry.get_ids("quests"):
		var id: String = String(id_variant)
		var data: Dictionary = registry.get_entry("quests", id)
		if String(data.get("type", "")) == "side_quest":
			continue
		if state_node.get_quest_state(id) == "locked" and evaluator.evaluate(data.get("requires"), true):
			state_node.set_quest_state(id, "available")
	_recheck_side_quests()
	_rechecking = false

## Re-evaluates every loaded side_quest's `available_when` (promoting locked ->
## available, data_templates.md section 16.5) and its `fail_state`/`ripple`
## entries. Kept separate from the quest_node/web `requires` promotion above
## so that re-running it (e.g. right after a node completes) never re-opens a
## web sibling a prior `_check_web_completion` deliberately locked back down.
func _recheck_side_quests() -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	for id_variant in registry.get_ids("quests"):
		var id: String = String(id_variant)
		var data: Dictionary = registry.get_entry("quests", id)
		if String(data.get("type", "")) != "side_quest":
			continue
		if state_node.get_quest_state(id) == "locked" and evaluator.evaluate(data.get("available_when"), true):
			state_node.set_quest_state(id, "available")
		_process_side_quest(id, data)

## Re-checks one side_quest's `fail_state` (while active/done) and fires any
## newly-matching `ripple[]` entries (data_templates.md section 6).
func _process_side_quest(id: String, data: Dictionary) -> void:
	var state_node: Node = get_node("/root/GameState")
	var state: String = state_node.get_quest_state(id)
	if state == "active" or state == "done":
		_check_side_quest_fail(id, data)
	_fire_side_quest_ripples(id, data)

## If `data.fail_state.when` passes, forces id to "failed" and starts
## `followup_quest` (if it's a known quests entry; otherwise warns and skips,
## Decision 2, docs/wiki/plans/step-14.md).
func _check_side_quest_fail(id: String, data: Dictionary) -> void:
	var fail_state: Dictionary = data.get("fail_state", {})
	if fail_state.is_empty():
		return
	if not get_node("/root/ConditionEvaluator").evaluate(fail_state.get("when")):
		return
	force_state(id, "failed")
	var followup_id: String = String(fail_state.get("followup_quest", ""))
	if followup_id.is_empty():
		return
	if get_node("/root/DataRegistry").has_entry("quests", followup_id):
		start_quest(followup_id)
	else:
		push_warning("[QuestRunner] side_quest '%s' fail_state.followup_quest '%s' not found" % [id, followup_id])

## Runs the effects of every `ripple[]` entry of id whose `when` now passes and
## has not already fired (GameState.side_quest_ripples_fired, tracked by index).
func _fire_side_quest_ripples(id: String, data: Dictionary) -> void:
	var state_node: Node = get_node("/root/GameState")
	var ripples: Array = data.get("ripple", [])
	if ripples.is_empty():
		return
	var fired: Array = state_node.side_quest_ripples_fired.get(id, [])
	var matcher: Callable = Callable(get_node("/root/ConditionEvaluator"), "evaluate")
	var effect_runner: Node = get_node("/root/EffectRunner")
	for index in SideQuestLogic.pending_ripples(ripples, fired, matcher):
		effect_runner.run((ripples[index] as Dictionary).get("effects", []))
		fired.append(index)
	state_node.side_quest_ripples_fired[id] = fired

## Picks `solution_id` for the active side_quest `quest_id` (quest_choice_made
## format "<quest_id>:<solution_id>", Decision 3, docs/wiki/plans/step-14.md):
## no-op if the quest isn't active, the solution is unknown, or it's not
## currently allowed (SideQuestLogic.solution_allowed: hidden_until/requires).
## Runs its effects, then marks the quest done unless its `fail_state` just
## became true (in which case it's failed instead, via _check_side_quest_fail).
func _apply_side_quest_solution(quest_id: String, solution_id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	if state_node.get_quest_state(quest_id) != "active":
		return
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("quests", quest_id)
	var solution: Dictionary = _find_solution(data, solution_id)
	if solution.is_empty():
		return
	var evaluator: Node = get_node("/root/ConditionEvaluator")
	# Use a passive-mode lambda so check conditions in solution requires
	# return false and do not run effects during the solution-allowed gate.
	var passive_matcher: Callable = func(cond: Variant) -> bool:
		return evaluator.evaluate(cond, true)
	if not SideQuestLogic.solution_allowed(solution, passive_matcher):
		return
	get_node("/root/EffectRunner").run(solution.get("effects", []))
	var fail_state: Dictionary = data.get("fail_state", {})
	var now_failed: bool = not fail_state.is_empty() and get_node("/root/ConditionEvaluator").evaluate(fail_state.get("when"))
	if now_failed:
		_check_side_quest_fail(quest_id, data)
	elif state_node.get_quest_state(quest_id) == "active":
		force_state(quest_id, "done")
	recheck_all()

## Returns `data.solutions[]`'s entry whose id matches solution_id, or {} if none.
func _find_solution(data: Dictionary, solution_id: String) -> Dictionary:
	for solution_variant in data.get("solutions", []):
		var solution: Dictionary = solution_variant
		if String(solution.get("id", "")) == solution_id:
			return solution
	return {}

func _on_data_loaded(_error_count: int) -> void:
	recheck_all()

## Handler for flag_set/trust_changed/influence_changed/faction_changed
## (different arities; default params absorb whichever args arrive, same
## pattern as kuwaderno.gd's _on_data_changed): any of these can flip a
## `requires` condition, so recheck every locked quest/web.
func _on_recheck_signal(_a: Variant = null, _b: Variant = null) -> void:
	recheck_all()

func _on_talk_to(npc_id: String) -> void:
	_dispatch_event({"type": "talk_to", "npc": npc_id})

func _on_action_finished(object_id: String, action_id: String) -> void:
	_dispatch_event({"type": "use_object", "object_id": object_id, "action_id": action_id})

## Routes a dialogue `choice_id` either to a side_quest's solution picker
## (format "<quest_id>:<solution_id>", Decision 3, docs/wiki/plans/step-14.md)
## or, for any other choice_id, to the normal quest_node `choice` objective dispatch.
func _on_choice_made(choice_id: String) -> void:
	var separator: int = choice_id.find(":")
	if separator > 0:
		var quest_id: String = choice_id.substr(0, separator)
		var registry: Node = get_node("/root/DataRegistry")
		if registry.has_entry("quests", quest_id) and String(registry.get_entry("quests", quest_id).get("type", "")) == "side_quest":
			_apply_side_quest_solution(quest_id, choice_id.substr(separator + 1))
			return
	_dispatch_event({"type": "choice", "choice_id": choice_id})

func _on_location_entered(location_id: String) -> void:
	_dispatch_event({"type": "go_to", "location": location_id})

func _on_minute_changed(_total_minutes: int) -> void:
	_check_have_item_objectives()

func _on_day_changed(day_index: int) -> void:
	_check_timers(day_index)
	_check_wait_until_objectives(day_index)

## Dispatches one event-driven objective check (go_to/talk_to/use_object/
## choice) against every available/active quest_node's current objective.
func _dispatch_event(event: Dictionary) -> void:
	var state_node: Node = get_node("/root/GameState")
	var registry: Node = get_node("/root/DataRegistry")
	for node_id in _quest_node_ids():
		var state: String = state_node.get_quest_state(node_id)
		if state != "available" and state != "active":
			continue
		var node: Dictionary = registry.get_entry("quests", node_id)
		var objectives: Array = node.get("objectives", [])
		var index: int = _objective_index(node_id)
		if index >= objectives.size():
			continue
		var obj: Dictionary = objectives[index]
		if QuestLogic.objective_met(obj, event):
			_advance(node_id)

## Polls every available/active quest_node whose current objective is
## have_item, re-checking it against GameState.item_count (Decision: re-run on
## every minute_changed tick rather than a dedicated inventory-change signal).
func _check_have_item_objectives() -> void:
	var state_node: Node = get_node("/root/GameState")
	var registry: Node = get_node("/root/DataRegistry")
	for node_id in _quest_node_ids():
		var state: String = state_node.get_quest_state(node_id)
		if state != "available" and state != "active":
			continue
		var node: Dictionary = registry.get_entry("quests", node_id)
		var objectives: Array = node.get("objectives", [])
		var index: int = _objective_index(node_id)
		if index >= objectives.size():
			continue
		var obj: Dictionary = objectives[index]
		if String(obj.get("type", "")) != "have_item":
			continue
		var count: int = state_node.item_count(String(obj.get("item", "")))
		if QuestLogic.objective_met(obj, {"type": "have_item", "count": count}):
			_advance(node_id)

## Polls every available/active quest_node whose current objective is
## wait_until, comparing today against the day it entered that objective. An
## "available" node with a wait_until as its first objective self-activates
## here (same as any other objective type does via _advance/_dispatch_event),
## so a requirement-free wait_until-only node (e.g. `arrival_first_week`,
## docs/wiki/plans/step-14.md) completes on its own in normal play.
func _check_wait_until_objectives(today: int) -> void:
	var state_node: Node = get_node("/root/GameState")
	var registry: Node = get_node("/root/DataRegistry")
	for node_id in _quest_node_ids():
		var state: String = state_node.get_quest_state(node_id)
		if state != "active" and state != "available":
			continue
		var node: Dictionary = registry.get_entry("quests", node_id)
		var objectives: Array = node.get("objectives", [])
		var index: int = _objective_index(node_id)
		if index >= objectives.size():
			continue
		var obj: Dictionary = objectives[index]
		if String(obj.get("type", "")) != "wait_until":
			continue
		if state == "available":
			start_quest(node_id)
		var progress: Dictionary = state_node.quest_progress.get(node_id, {})
		var started_day: int = int(progress.get("objective_started_day", today))
		if QuestLogic.objective_met(obj, {"type": "wait_until", "day": today, "start_day": started_day}):
			_advance(node_id)

## Checks every active quest_node's timers for expiry; on expiry runs the
## timer's on_expire effects, emits EventBus.quest_timer_expired, and fails
## the node (Decision 6, docs/wiki/plans/step-13.md).
func _check_timers(today: int) -> void:
	var state_node: Node = get_node("/root/GameState")
	var registry: Node = get_node("/root/DataRegistry")
	var effect_runner: Node = get_node("/root/EffectRunner")
	var event_bus: Node = get_node("/root/EventBus")
	for timer_entry_variant in state_node.quest_timers.duplicate():
		var timer_entry: Dictionary = timer_entry_variant
		var node_id: String = String(timer_entry.get("quest_id", ""))
		if state_node.get_quest_state(node_id) != "active":
			continue
		var node: Dictionary = registry.get_entry("quests", node_id)
		var timer_id: String = String(timer_entry.get("timer_id", ""))
		var timer_def: Dictionary = _find_timer(node, timer_id)
		if timer_def.is_empty():
			continue
		var start_day: int = int(timer_entry.get("start_day", today))
		if QuestLogic.timer_expired(timer_def, start_day, today):
			effect_runner.run(timer_def.get("on_expire", []))
			event_bus.quest_timer_expired.emit(node_id, timer_id)
			force_state(node_id, "failed")

## Advances node_id's current objective by one: activates it first if it was
## only "available" (per start_quest), emits quest_objective_completed, then
## either enters the next objective or completes the node.
func _advance(node_id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	if state_node.get_quest_state(node_id) == "available":
		start_quest(node_id)
	var node: Dictionary = get_node("/root/DataRegistry").get_entry("quests", node_id)
	var objectives: Array = node.get("objectives", [])
	var progress: Dictionary = state_node.quest_progress.get(node_id, {"objective_index": 0})
	var index: int = int(progress.get("objective_index", 0))
	var obj: Dictionary = objectives[index] if index < objectives.size() else {}
	get_node("/root/EventBus").quest_objective_completed.emit(node_id, String(obj.get("id", "")))
	index += 1
	progress["objective_index"] = index
	state_node.quest_progress[node_id] = progress
	if index >= objectives.size():
		_complete_node(node_id, node)
	else:
		_enter_objective(node_id, node, index)

## Records bookkeeping needed when node_id's progress enters objectives[index]
## (currently: wait_until's start day).
func _enter_objective(node_id: String, node: Dictionary, index: int) -> void:
	var objectives: Array = node.get("objectives", [])
	if index >= objectives.size():
		return
	var obj: Dictionary = objectives[index]
	if String(obj.get("type", "")) != "wait_until":
		return
	var state_node: Node = get_node("/root/GameState")
	var progress: Dictionary = state_node.quest_progress.get(node_id, {})
	progress["objective_started_day"] = get_node("/root/GameClock").get_day_index()
	state_node.quest_progress[node_id] = progress

## Runs node_id's on_complete effects, then force-marks it done (which handles
## timer cleanup, unlocks and the parent web's clear check), then rechecks
## every quest/side_quest's gating condition: a `quest` condition keyed on
## node_id's new "done" state (e.g. a side_quest's `available_when`, per
## `arrival_first_week` -> `bullying_court`) can only be re-evaluated once this
## node's own state is actually "done", which is after on_complete's own
## set_flag/etc. effects already triggered a recheck mid-flight.
func _complete_node(node_id: String, node: Dictionary) -> void:
	get_node("/root/EffectRunner").run(node.get("on_complete", []))
	force_state(node_id, "done")
	_recheck_side_quests()

## Promotes every `unlocks` target that is a known, currently-locked quest/web
## id to "available" (Decision 4: unknown targets are ignored silently at runtime).
func _process_unlocks(node: Dictionary) -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	for target_variant in node.get("unlocks", []):
		var target_id: String = String(target_variant)
		if not registry.has_entry("quests", target_id):
			continue
		if state_node.get_quest_state(target_id) == "locked":
			state_node.set_quest_state(target_id, "available")

## If node_id belongs to a web whose done-node count has now reached
## min_nodes_to_clear, marks the web done and locks any still-available/active
## sibling nodes (Decision 5: moot, not failed).
func _check_web_completion(node_id: String) -> void:
	var registry: Node = get_node("/root/DataRegistry")
	var state_node: Node = get_node("/root/GameState")
	for web_id_variant in registry.get_ids("quests"):
		var web_id: String = String(web_id_variant)
		var web: Dictionary = registry.get_entry("quests", web_id)
		if String(web.get("type", "")) != "web":
			continue
		var nodes: Array = web.get("nodes", [])
		if not nodes.has(node_id):
			continue
		if state_node.get_quest_state(web_id) == "done":
			continue
		var done_count: int = 0
		for sibling_variant in nodes:
			if state_node.get_quest_state(String(sibling_variant)) == "done":
				done_count += 1
		if done_count < int(web.get("min_nodes_to_clear", 1)):
			continue
		state_node.set_quest_state(web_id, "done")
		for sibling_variant in nodes:
			var sibling_id: String = String(sibling_variant)
			var sibling_state: String = state_node.get_quest_state(sibling_id)
			if sibling_state == "available" or sibling_state == "active":
				state_node.set_quest_state(sibling_id, "locked")

## Returns every loaded quests[] id whose type is "quest_node" (excludes webs).
func _quest_node_ids() -> PackedStringArray:
	var registry: Node = get_node("/root/DataRegistry")
	var ids: PackedStringArray = PackedStringArray()
	for id_variant in registry.get_ids("quests"):
		var id: String = String(id_variant)
		if String(registry.get_entry("quests", id).get("type", "")) == "quest_node":
			ids.append(id)
	return ids

## Returns node_id's current objective_index (0 if it has no progress yet).
func _objective_index(node_id: String) -> int:
	var progress: Dictionary = get_node("/root/GameState").quest_progress.get(node_id, {})
	return int(progress.get("objective_index", 0))

## Returns node's timers[] entry matching timer_id, or {} if none.
func _find_timer(node: Dictionary, timer_id: String) -> Dictionary:
	for timer_variant in node.get("timers", []):
		var timer: Dictionary = timer_variant
		if String(timer.get("id", "")) == timer_id:
			return timer
	return {}

## Removes every GameState.quest_timers entry belonging to id.
func _remove_timers(id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	var kept: Array = []
	for timer_entry_variant in state_node.quest_timers:
		if String((timer_entry_variant as Dictionary).get("quest_id", "")) != id:
			kept.append(timer_entry_variant)
	state_node.quest_timers = kept
