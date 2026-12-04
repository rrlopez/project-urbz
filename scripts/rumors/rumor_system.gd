class_name RumorSystemAutoload
extends Node
## Autoload (registered after GameState/EffectRunner in project.godot
## [autoload]). Owns rumor spread/belief/correction (data_templates.md section
## 14): starting a rumor, ticking its reach up every in-game hour via
## RumorLogic.spread_step (treating every one of its declared `channels` as
## always "active" — no radio/social-media broadcast simulation exists yet),
## auto-believing it once reach hits 1.0, and handling a player-triggered
## correction. GameState only stores the raw `rumors` array
## (scripts/core/game_state.gd); this autoload is the single place that calls
## its mutating functions.

func _ready() -> void:
	get_node("/root/EventBus").hour_changed.connect(_on_hour_changed)

## `start_rumor` effect (data_templates.md section 2): starts rumor_id
## spreading from reach 0.0 (GameState.start_rumor is idempotent). Warns
## (never errors) if rumor_id has no data/rumors entry.
func start_rumor(rumor_id: String) -> void:
	if not get_node("/root/DataRegistry").has_entry("rumors", rumor_id):
		push_warning("[RumorSystem] start_rumor: unknown rumor '%s'" % rumor_id)
		return
	get_node("/root/GameState").start_rumor(rumor_id)

## Handler for EventBus.hour_changed: advances every started, not-yet-corrected
## rumor's reach by one spread_step, believing it once reach reaches 1.0.
func _on_hour_changed(_hour: int) -> void:
	var state_node: Node = get_node("/root/GameState")
	var registry: Node = get_node("/root/DataRegistry")
	for entry_variant in (state_node.rumors as Array).duplicate():
		var entry: Dictionary = entry_variant
		var rumor_id: String = String(entry.get("id", ""))
		if bool(entry.get("corrected", false)) or bool(entry.get("believed", false)):
			continue
		var data: Dictionary = registry.get_entry("rumors", rumor_id)
		if data.is_empty():
			continue
		var channels: Dictionary = data.get("channels", {})
		var new_reach: float = RumorLogic.spread_step(
			float(entry.get("reach", 0.0)), float(data.get("spread_rate", 0.0)), channels, channels.keys()
		)
		state_node.set_rumor_reach(rumor_id, new_reach)
		if new_reach >= 1.0:
			believe(rumor_id)

## Runs rumor_id's `effects_when_believed` (if not already believed/corrected)
## then marks it believed. No-op if rumor_id was never started or has no data.
func believe(rumor_id: String) -> void:
	var state_node: Node = get_node("/root/GameState")
	var entry: Dictionary = state_node.get_rumor_entry(rumor_id)
	if entry.is_empty() or bool(entry.get("believed", false)) or bool(entry.get("corrected", false)):
		return
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("rumors", rumor_id)
	get_node("/root/EffectRunner").run(data.get("effects_when_believed", []))
	state_node.believe_rumor(rumor_id)

## Attempts to correct rumor_id with correction_id: stops its spread/belief if
## correction_id is in its `can_be_corrected_by` (RumorLogic.is_corrected);
## warns (never errors) and no-ops for an unlisted correction id or an unknown rumor.
func correct(rumor_id: String, correction_id: String) -> void:
	var data: Dictionary = get_node("/root/DataRegistry").get_entry("rumors", rumor_id)
	if data.is_empty():
		push_warning("[RumorSystem] correct: unknown rumor '%s'" % rumor_id)
		return
	if not RumorLogic.is_corrected(data, correction_id):
		push_warning("[RumorSystem] correct: '%s' is not a valid correction for rumor '%s'" % [correction_id, rumor_id])
		return
	get_node("/root/GameState").correct_rumor(rumor_id, correction_id)
