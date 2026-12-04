extends GutTest
## Pure DialogueLogic tests (variant matching, text fallback); no autoloads involved.

func _always_true(_cond: Variant) -> bool:
	return true

func _always_false(_cond: Variant) -> bool:
	return false

func test_resolve_node_plain_node_returns_itself() -> void:
	var node: Dictionary = {"text_key": "lola.menu", "next": "work"}
	var result: Dictionary = DialogueLogic.resolve_node(node, _always_true)
	assert_eq(result.text_key, "lola.menu")
	assert_eq(result.next, "work")
	assert_false(result.end)
	assert_eq(result.speaker, "")

func test_resolve_node_speaker_override_is_passed_through() -> void:
	var node: Dictionary = {"speaker": "narrator", "text_key": "intro.arrival", "next": "work"}
	var result: Dictionary = DialogueLogic.resolve_node(node, _always_true)
	assert_eq(result.speaker, "narrator")

func test_resolve_node_first_matching_variant_wins() -> void:
	var node: Dictionary = {"variants": [
		{"when": {"flag": "a"}, "text_key": "first", "next": "n1"},
		{"when": {}, "text_key": "default", "next": "n2"},
	]}
	var matcher: Callable = func(cond: Variant) -> bool: return cond == {"flag": "a"}
	var result: Dictionary = DialogueLogic.resolve_node(node, matcher)
	assert_eq(result.text_key, "first")
	assert_eq(result.next, "n1")

func test_resolve_node_unmet_when_skipped_falls_to_default() -> void:
	var node: Dictionary = {"variants": [
		{"when": {"flag": "never"}, "text_key": "first", "next": "n1"},
		{"when": {}, "text_key": "default", "next": "n2"},
	]}
	var matcher: Callable = func(cond: Variant) -> bool: return cond.is_empty()
	var result: Dictionary = DialogueLogic.resolve_node(node, matcher)
	assert_eq(result.text_key, "default")
	assert_eq(result.next, "n2")

func test_resolve_node_no_matching_variant_ends() -> void:
	var node: Dictionary = {"variants": [
		{"when": {"flag": "never"}, "text_key": "first", "next": "n1"},
	]}
	var result: Dictionary = DialogueLogic.resolve_node(node, _always_false)
	assert_true(result.end)
	assert_eq(result.text_key, "")

func test_visible_choices_requires_hides_choice() -> void:
	var choices: Array = [
		{"text_key": "a", "requires": {"flag": "has_it"}},
		{"text_key": "b"},
	]
	var matcher: Callable = func(cond: Variant) -> bool: return cond == null
	var result: Array = DialogueLogic.visible_choices(choices, matcher)
	assert_eq(result.size(), 1)
	assert_eq(result[0].text_key, "b")

func test_resolve_text_prefers_known_key() -> void:
	var texts: Dictionary = {"lola.menu": "So? Kape or wala?"}
	assert_eq(DialogueLogic.resolve_text("lola.menu", "", texts), "So? Kape or wala?")

func test_resolve_text_falls_back_to_inline_text() -> void:
	var texts: Dictionary = {}
	assert_eq(DialogueLogic.resolve_text("missing.key", "inline line", texts), "inline line")

func test_resolve_text_falls_back_to_key_itself() -> void:
	var texts: Dictionary = {}
	assert_eq(DialogueLogic.resolve_text("missing.key", "", texts), "missing.key")
