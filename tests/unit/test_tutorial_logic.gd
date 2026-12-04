extends GutTest
## Covers TutorialLogic.next_step (pure, Step 20 plan).

var _steps: Array = [
	{"id": "move", "text_key": "tutorial.move"},
	{"id": "interact", "text_key": "tutorial.interact"},
	{"id": "needs", "text_key": "tutorial.needs"},
]

func test_returns_first_step_when_none_completed() -> void:
	assert_eq(TutorialLogic.next_step(_steps, []).get("id"), "move")

func test_skips_completed_steps_in_order() -> void:
	assert_eq(TutorialLogic.next_step(_steps, ["move"]).get("id"), "interact")

func test_returns_empty_when_all_completed() -> void:
	assert_eq(TutorialLogic.next_step(_steps, ["move", "interact", "needs"]), {})

func test_order_is_independent_of_completed_array_order() -> void:
	assert_eq(TutorialLogic.next_step(_steps, ["needs", "move"]).get("id"), "interact")
