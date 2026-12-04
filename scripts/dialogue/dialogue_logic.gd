class_name DialogueLogic
extends RefCounted
## Pure, static dialogue node math (data_templates.md section 7). No autoload
## access — DialogueRunner (scripts/dialogue/dialogue_runner.gd) holds state
## and calls into this with an injected `matcher` Callable (ConditionEvaluator
## .evaluate in production), same pattern as ScheduleResolver.

## Resolves one dialogue node into {text_key, text, next, end, choices}: for a
## `variants[]` node, the first variant whose `when` matches wins (a plain `{}`
## variant always matches, acting as the default); no match at all means the
## node has nothing to show, so `end` comes back true with an empty text_key.
## A plain node (text_key at the top level, no `variants`) resolves to itself.
static func resolve_node(node: Dictionary, matcher: Callable) -> Dictionary:
	if node.has("variants"):
		for variant_variant in (node["variants"] as Array):
			var variant: Dictionary = variant_variant
			if matcher.call(variant.get("when")):
				return _branch_result(variant)
		return {"text_key": "", "text": "", "next": "", "end": true, "choices": [], "speaker": ""}
	return _branch_result(node)

## Filters choices down to the ones whose `requires` condition passes (missing
## `requires` means always visible, since matcher.call(null) is true for
## ConditionEvaluator.evaluate).
static func visible_choices(choices: Array, matcher: Callable) -> Array:
	var result: Array = []
	for choice_variant in choices:
		var choice: Dictionary = choice_variant
		if matcher.call(choice.get("requires")):
			result.append(choice)
	return result

## Resolves display text for a node/choice/variant: `key` looked up in texts
## (data/text/en.json) first, then the inline `text` fallback, then the key
## itself (visible-but-ugly fallback rather than a blank line).
static func resolve_text(key: String, inline: String, texts: Dictionary) -> String:
	if texts.has(key):
		return String(texts[key])
	if not inline.is_empty():
		return inline
	return key

## Shared {text_key, text, next, end, choices, speaker} extraction for a node
## or variant Dictionary. `speaker` is "" unless the branch overrides the
## dialogue-level speaker (data_templates.md section 7, Step 21 readability
## pass); DialogueRunner falls back to the dialogue's own speaker when empty.
static func _branch_result(branch: Dictionary) -> Dictionary:
	return {
		"text_key": String(branch.get("text_key", "")),
		"text": String(branch.get("text", "")),
		"next": String(branch.get("next", "")),
		"end": bool(branch.get("end", false)),
		"choices": branch.get("choices", []),
		"speaker": String(branch.get("speaker", "")),
	}
