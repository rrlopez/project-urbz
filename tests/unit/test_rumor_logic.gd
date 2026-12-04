extends GutTest
## Pure RumorLogic math: spread_step (channel weighting) and is_corrected
## (step-17 plan task 2).

func test_spread_step_adds_weighted_channels() -> void:
	var channels: Dictionary = {"gossip": 1.0, "radio": 2.0}
	var new_reach: float = RumorLogic.spread_step(0.0, 0.1, channels, ["gossip"])
	assert_almost_eq(new_reach, 0.1, 0.001)

func test_spread_step_radio_and_social_spread_faster_than_gossip_alone() -> void:
	var channels: Dictionary = {"gossip": 1.0, "radio": 2.0, "social_media": 3.0}
	var gossip_only: float = RumorLogic.spread_step(0.0, 0.1, channels, ["gossip"])
	var radio_and_social: float = RumorLogic.spread_step(0.0, 0.1, channels, ["radio", "social_media"])
	assert_gt(radio_and_social, gossip_only)

func test_spread_step_clamps_to_one() -> void:
	var channels: Dictionary = {"gossip": 1.0}
	assert_eq(RumorLogic.spread_step(0.9, 1.0, channels, ["gossip"]), 1.0)

func test_spread_step_clamps_to_zero() -> void:
	var channels: Dictionary = {}
	assert_eq(RumorLogic.spread_step(0.0, -1.0, channels, []), 0.0)

func test_spread_step_ignores_channels_not_active() -> void:
	var channels: Dictionary = {"gossip": 1.0, "radio": 2.0}
	assert_eq(RumorLogic.spread_step(0.0, 0.1, channels, ["radio"]), 0.2)

func test_is_corrected_true_when_listed() -> void:
	var data: Dictionary = {"can_be_corrected_by": ["correction_a", "correction_b"]}
	assert_true(RumorLogic.is_corrected(data, "correction_a"))

func test_is_corrected_false_when_not_listed() -> void:
	var data: Dictionary = {"can_be_corrected_by": ["correction_a"]}
	assert_false(RumorLogic.is_corrected(data, "correction_unknown"))

func test_is_corrected_false_when_list_missing() -> void:
	assert_false(RumorLogic.is_corrected({}, "anything"))
