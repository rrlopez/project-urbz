extends GutTest
## Covers TutorialPrompt's blocking-UI hide behavior (Step 21 readability
## pass): hides while a dialogue, the Kuwaderno or a menu is open, without
## losing the current step, and re-shows once every blocker has closed.

const TutorialPromptScene: PackedScene = preload("res://scenes/ui/tutorial_prompt.tscn")

var _prompt: TutorialPrompt
var _event_bus: Node

func before_each() -> void:
	_event_bus = get_node("/root/EventBus")
	_prompt = TutorialPromptScene.instantiate()
	add_child_autofree(_prompt)
	_prompt.show_step("Move with WASD", "")

func test_shows_step_normally() -> void:
	assert_true(_prompt.visible)

func test_hides_while_dialogue_open_and_reshows_after() -> void:
	_event_bus.dialogue_started.emit("lola_pacing_intro")
	assert_false(_prompt.visible)
	_event_bus.dialogue_ended.emit("lola_pacing_intro")
	assert_true(_prompt.visible)

func test_hides_while_kuwaderno_open_and_reshows_after() -> void:
	_event_bus.kuwaderno_opened.emit()
	assert_false(_prompt.visible)
	_event_bus.kuwaderno_closed.emit()
	assert_true(_prompt.visible)

func test_hides_while_menu_open_and_reshows_after() -> void:
	_event_bus.menu_opened.emit()
	assert_false(_prompt.visible)
	_event_bus.menu_closed.emit()
	assert_true(_prompt.visible)

func test_stays_hidden_until_every_blocker_closes() -> void:
	_event_bus.dialogue_started.emit("lola_pacing_intro")
	_event_bus.menu_opened.emit()
	_event_bus.dialogue_ended.emit("lola_pacing_intro")
	assert_false(_prompt.visible, "still hidden: menu_opened has no matching menu_closed yet")
	_event_bus.menu_closed.emit()
	assert_true(_prompt.visible)

func test_hide_step_hides_regardless_of_blocking_state() -> void:
	_prompt.hide_step()
	assert_false(_prompt.visible)
