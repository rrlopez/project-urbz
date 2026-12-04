extends GutTest
## Covers TutorialDirector (Step 20 plan task 7): shows the first
## not-yet-completed step, advances on move input / matching EventBus
## signals, and skips already-completed steps on resume (e.g. after a load).

var _director: TutorialDirector
var _state: Node

func before_each() -> void:
	get_node("/root/DataRegistry").load_all()
	_state = get_node("/root/GameState")
	_state.reset()
	_director = TutorialDirector.new()
	add_child_autofree(_director)

func after_each() -> void:
	_state.reset()

func test_shows_first_step_on_ready() -> void:
	assert_eq(_director._current_step.get("id"), "move")

func test_move_input_completes_move_step_and_advances() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "move_up"
	event.pressed = true
	_director._unhandled_input(event)
	assert_true(_state.is_tutorial_step_completed("move"))
	assert_eq(_director._current_step.get("id"), "interact")

func test_matching_event_completes_current_step() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "move_up"
	event.pressed = true
	_director._unhandled_input(event)  # move -> interact
	get_node("/root/EventBus").interact_target_changed.emit(null)
	assert_true(_state.is_tutorial_step_completed("interact"))
	assert_eq(_director._current_step.get("id"), "needs")

func test_event_for_a_step_that_is_not_current_is_ignored() -> void:
	get_node("/root/EventBus").kuwaderno_opened.emit()
	assert_false(_state.is_tutorial_step_completed("kuwaderno"))
	assert_eq(_director._current_step.get("id"), "move")

func test_resume_skips_already_completed_steps() -> void:
	_state.complete_tutorial_step("move")
	_state.complete_tutorial_step("interact")
	var resumed: TutorialDirector = TutorialDirector.new()
	add_child_autofree(resumed)
	assert_eq(resumed._current_step.get("id"), "needs")

func test_hides_prompt_once_every_step_is_completed() -> void:
	for id in ["move", "interact", "needs", "kuwaderno", "routines"]:
		_state.complete_tutorial_step(id)
	var resumed: TutorialDirector = TutorialDirector.new()
	add_child_autofree(resumed)
	assert_eq(resumed._current_step, {})
	assert_false(resumed._prompt.visible)
