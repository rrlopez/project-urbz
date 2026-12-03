extends GutTest

const SAMPLE_RULES: Dictionary = {
	"effects": [
		{"trait": "afraid", "gte": 0.7, "modifiers": ["dialogue_nervous_variant", "avoid_public_blocks", "refuse_risky_favors"]},
		{"trait": "bold", "gte": 0.7, "modifiers": ["join_protests", "confront_antagonists"]},
	],
}

const MEMORY_RULES: Dictionary = {
	"decay_per_week": {"private": 0.25, "public": 0.1},
	"min_weight": 0.0,
}

func test_active_modifiers_below_threshold_is_empty() -> void:
	var modifiers: PackedStringArray = TraitRules.active_modifiers({"afraid": 0.69}, SAMPLE_RULES)
	assert_eq(modifiers.size(), 0)

func test_active_modifiers_at_or_above_threshold() -> void:
	var modifiers: PackedStringArray = TraitRules.active_modifiers({"afraid": 0.7}, SAMPLE_RULES)
	assert_true(modifiers.has("avoid_public_blocks"))
	assert_true(modifiers.has("dialogue_nervous_variant"))
	assert_true(modifiers.has("refuse_risky_favors"))

func test_active_modifiers_only_for_traits_present() -> void:
	var modifiers: PackedStringArray = TraitRules.active_modifiers({"afraid": 0.8, "bold": 0.9}, SAMPLE_RULES)
	assert_true(modifiers.has("join_protests"))
	assert_true(modifiers.has("avoid_public_blocks"))
	assert_eq(modifiers.size(), 5)

func test_decay_memories_private_rate_per_week() -> void:
	var memories: Array = [{"tag": "ignored_debt", "day": 1, "weight": 1.0, "public": false}]
	var result: Array = TraitRules.decay_memories(memories, 7, MEMORY_RULES)
	assert_almost_eq(float(result[0].weight), 0.75, 0.001)

func test_decay_memories_public_rate_per_week() -> void:
	var memories: Array = [{"tag": "helped_store", "day": 1, "weight": 1.0, "public": true}]
	var result: Array = TraitRules.decay_memories(memories, 7, MEMORY_RULES)
	assert_almost_eq(float(result[0].weight), 0.9, 0.001)

func test_decay_memories_prorates_by_day() -> void:
	var memories: Array = [{"tag": "ignored_debt", "day": 1, "weight": 1.0, "public": false}]
	var result: Array = TraitRules.decay_memories(memories, 1, MEMORY_RULES)
	assert_almost_eq(float(result[0].weight), 1.0 - 0.25 / 7.0, 0.0001)

func test_decay_memories_removes_at_min_weight() -> void:
	var memories: Array = [{"tag": "ignored_debt", "day": 1, "weight": 0.1, "public": false}]
	var result: Array = TraitRules.decay_memories(memories, 70, MEMORY_RULES)
	assert_eq(result.size(), 0)

func test_decay_memories_does_not_mutate_input() -> void:
	var memories: Array = [{"tag": "ignored_debt", "day": 1, "weight": 1.0, "public": false}]
	TraitRules.decay_memories(memories, 7, MEMORY_RULES)
	assert_eq(float(memories[0].weight), 1.0)
