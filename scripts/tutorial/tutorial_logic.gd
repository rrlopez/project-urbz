class_name TutorialLogic
extends RefCounted
## Pure step-selection logic for TutorialDirector (scripts/tutorial/tutorial_director.gd):
## no autoload/scene-tree access, safe to unit test directly.

## Returns the first entry in steps (data/tutorial/tutorial_steps.json order)
## whose "id" is not in completed_ids, or {} if every step is already done.
static func next_step(steps: Array, completed_ids: Array) -> Dictionary:
	for step_variant in steps:
		var step: Dictionary = step_variant
		if not completed_ids.has(String(step.get("id", ""))):
			return step
	return {}
