extends GutTest
## Pure ScheduleResolver tests (block lookup, midnight wrap, 24:00, gaps);
## no autoloads involved.

func _always_false(_cond: Variant, _override_id: String) -> bool:
	return false

func test_parse_hhmm_parses_normal_times() -> void:
	assert_eq(ScheduleResolver.parse_hhmm("00:00"), 0)
	assert_eq(ScheduleResolver.parse_hhmm("05:30"), 330)
	assert_eq(ScheduleResolver.parse_hhmm("23:59"), 1439)

func test_parse_hhmm_parses_24_00_as_1440() -> void:
	assert_eq(ScheduleResolver.parse_hhmm("24:00"), 1440)

func test_block_contains_minute_simple_range() -> void:
	var block: Dictionary = {"from": "09:00", "to": "18:00"}
	assert_true(ScheduleResolver.block_contains_minute(block, 540))
	assert_true(ScheduleResolver.block_contains_minute(block, 1079))
	assert_false(ScheduleResolver.block_contains_minute(block, 1080))
	assert_false(ScheduleResolver.block_contains_minute(block, 0))

func test_block_contains_minute_wraps_past_midnight() -> void:
	var block: Dictionary = {"from": "21:00", "to": "05:30"}
	assert_true(ScheduleResolver.block_contains_minute(block, 1260)) # 21:00
	assert_true(ScheduleResolver.block_contains_minute(block, 0)) # midnight
	assert_true(ScheduleResolver.block_contains_minute(block, 329)) # 05:29
	assert_false(ScheduleResolver.block_contains_minute(block, 330)) # 05:30
	assert_false(ScheduleResolver.block_contains_minute(block, 720)) # noon

func test_block_contains_minute_24_00_covers_rest_of_day() -> void:
	var block: Dictionary = {"from": "00:00", "to": "24:00"}
	assert_true(ScheduleResolver.block_contains_minute(block, 0))
	assert_true(ScheduleResolver.block_contains_minute(block, 1439))

func test_active_block_returns_matching_block() -> void:
	var blocks: Array = [
		{"from": "05:00", "to": "09:00", "location": "a"},
		{"from": "09:00", "to": "18:00", "location": "b"},
	]
	assert_eq(ScheduleResolver.active_block(blocks, 600).location, "b")

func test_active_block_returns_empty_on_gap() -> void:
	var blocks: Array = [
		{"from": "09:00", "to": "12:00", "location": "a"},
		{"from": "14:00", "to": "18:00", "location": "b"},
	]
	assert_eq(ScheduleResolver.active_block(blocks, 780), {}) # 13:00, between blocks

func test_active_block_prefers_higher_priority_on_overlap() -> void:
	var blocks: Array = [
		{"from": "09:00", "to": "18:00", "location": "low", "_priority": -1},
		{"from": "10:00", "to": "11:00", "location": "high", "_priority": 10},
	]
	assert_eq(ScheduleResolver.active_block(blocks, 630).location, "high") # 10:30

func test_resolve_blocks_falls_back_to_weekday_when_day_type_missing() -> void:
	var npc: Dictionary = {"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]}}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "payday", _always_false)
	assert_eq(blocks.size(), 1)
	assert_eq(blocks[0].location, "home")

func test_resolve_blocks_unmatched_override_not_applied() -> void:
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "o1", "when": {"flag": "never"}, "priority": 5,
				"add_blocks": [{"day_type": "weekday", "from": "10:00", "to": "11:00", "location": "extra"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", _always_false)
	assert_eq(blocks.size(), 1, "unmatched override's add_blocks must not be applied")

func test_resolve_blocks_higher_priority_replace_wins() -> void:
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "low", "when": {}, "priority": 1, "replace_day_type": "weekday",
				"blocks": [{"from": "00:00", "to": "24:00", "location": "low_place"}]},
			{"id": "high", "when": {}, "priority": 10, "replace_day_type": "weekday",
				"blocks": [{"from": "00:00", "to": "24:00", "location": "high_place"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", func(_c, _id): return true)
	assert_eq(blocks.size(), 1)
	assert_eq(blocks[0].location, "high_place")

func test_resolve_blocks_add_blocks_layers_on_top_of_base() -> void:
	var npc: Dictionary = {
		"schedules": {"weekday": [{"from": "00:00", "to": "24:00", "location": "home"}]},
		"schedule_overrides": [
			{"id": "extra", "when": {}, "priority": 5,
				"add_blocks": [{"day_type": "weekday", "from": "10:00", "to": "11:00", "location": "extra"}]},
		],
	}
	var blocks: Array = ScheduleResolver.resolve_blocks(npc, "weekday", func(_c, _id): return true)
	assert_eq(blocks.size(), 2)
	assert_eq(ScheduleResolver.active_block(blocks, 630).location, "extra") # 10:30
	assert_eq(ScheduleResolver.active_block(blocks, 60).location, "home") # 01:00
