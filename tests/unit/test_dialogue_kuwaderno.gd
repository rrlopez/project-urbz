extends GutTest
## A dialogue choice's `add_debt`/`add_clue` effects land in GameState and
## emit EventBus signals immediately (step-11 plan task 10, kuwaderno.md
## "Dialogue-triggered add_debt/add_clue effects show up in the Kuwaderno
## immediately" requirement).

var _runner: Node
var _event_bus: Node

func before_each() -> void:
	_runner = get_node("/root/DialogueRunner")
	_event_bus = get_node("/root/EventBus")
	get_node("/root/GameState").reset()
	get_node("/root/DataRegistry").load_all()

func after_each() -> void:
	if bool(_runner.get("is_open")):
		_runner.end()
	get_node("/root/GameState").reset()

func test_lola_offer_help_choice_adds_a_debt() -> void:
	watch_signals(_event_bus)
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help -> set_flag + add_debt, end: true
	var state: Node = get_node("/root/GameState")
	assert_eq(state.debts.size(), 1)
	assert_eq(state.debts[0].npc, "lola_pacing")
	assert_signal_emitted(_event_bus, "debt_added")

func test_jun_jun_ask_route_choice_adds_a_clue() -> void:
	watch_signals(_event_bus)
	_runner.start("jun_jun_pacheco_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.ask_route -> set_flag + add_clue, end: true
	var state: Node = get_node("/root/GameState")
	assert_true(state.clues.has("stamp_clerk_rumor"))
	assert_signal_emitted(_event_bus, "clue_added")
