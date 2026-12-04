class_name RumorLogic
extends RefCounted
## Pure, static rumor math (data_templates.md section 14). No state, no
## autoload access — RumorSystem (scripts/rumors/rumor_system.gd) holds the
## state and calls into this, same pattern as QuestLogic/LifecycleLogic.

## Returns the new reach (clamped 0..1) after one spread tick: reach plus
## spread_rate times the sum of channels[c] for every c in active_channels
## (channels not in active_channels don't contribute). channels is a rumor's
## `channels` Dictionary (channel id -> weight, e.g. {"gossip": 1.0, "radio":
## 2.0, "social_media": 3.0}); a higher-weight active channel (radio/social_media)
## spreads a rumor faster than gossip alone.
static func spread_step(reach: float, spread_rate: float, channels: Dictionary, active_channels: Array) -> float:
	var weight_sum: float = 0.0
	for channel_variant in active_channels:
		var channel_id: String = String(channel_variant)
		weight_sum += float(channels.get(channel_id, 0.0))
	return clampf(reach + spread_rate * weight_sum, 0.0, 1.0)

## Returns whether correction_id is one of rumor_data's `can_be_corrected_by`
## list (data_templates.md section 14); an unlisted correction id never stops
## a rumor.
static func is_corrected(rumor_data: Dictionary, correction_id: String) -> bool:
	var corrections: Array = rumor_data.get("can_be_corrected_by", [])
	return corrections.has(correction_id)
