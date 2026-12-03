extends GutTest
## Step 12 demonstration case (npc-traits-memory.md): helping Lola Pacing's
## store (pc.offer_help) changes her `trusting` trait, adds the
## `helped_store` memory, and her greeting variant changes afterward.

var _runner: Node
var _state: Node

func before_each() -> void:
	_runner = get_node("/root/DialogueRunner")
	_state = get_node("/root/GameState")
	_state.reset()
	get_node("/root/DataRegistry").load_all()

func after_each() -> void:
	if bool(_runner.get("is_open")):
		_runner.end()
	_state.reset()

func test_offer_help_choice_raises_trusting_trait() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help
	assert_almost_eq(_state.get_trait("lola_pacing", "trusting"), 0.7, 0.0001)

func test_offer_help_choice_adds_helped_store_memory() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help
	assert_true(_state.has_memory("lola_pacing", "helped_store"))

func test_greeting_shows_grateful_variant_after_helping() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	_runner.start("lola_pacing_intro")
	var params: Array = get_signal_parameters(event_bus, "dialogue_line_shown", 0)
	var texts: Dictionary = get_node("/root/DataRegistry").get_entry("text", "en")
	assert_eq(params[1], texts["lola.greet.grateful"], "grateful variant should show once helped_store memory exists")

func test_greeting_before_helping_does_not_show_grateful_variant() -> void:
	var event_bus: Node = get_node("/root/EventBus")
	watch_signals(event_bus)
	_runner.start("lola_pacing_intro")
	var params: Array = get_signal_parameters(event_bus, "dialogue_line_shown", 0)
	var texts: Dictionary = get_node("/root/DataRegistry").get_entry("text", "en")
	assert_eq(params[1], texts["lola.intro.first"], "first-time greeting should show before any help")

func test_debug_label_reflects_trait_and_memory_after_helping() -> void:
	_runner.start("lola_pacing_intro")
	_runner.continue_dialogue()
	_runner.choose(0) # pc.offer_help
	var panel: DebugPanel = load("res://scenes/ui/debug_panel.tscn").instantiate()
	add_child_autofree(panel)
	var npc_ids: PackedStringArray = get_node("/root/DataRegistry").get_ids("npcs")
	var lola_index: int = npc_ids.find("lola_pacing")
	var cycle_button: Button = panel.get_node("Panel/VBox/CycleNpcButton")
	for i in range(lola_index):
		cycle_button.pressed.emit()
	var label: Label = panel.get_node("Panel/VBox/NpcTraitsLabel")
	assert_true(label.text.contains("trusting=0.70"))
	assert_true(label.text.contains("helped_store"))
