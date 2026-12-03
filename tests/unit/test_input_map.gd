extends GutTest
## Verifies the InputMap actions required by docs/wiki/systems/input-controls.md and
## this step's new actions (debug_toggle, tab_previous, tab_next) exist and are bound.

const CARD_ACTIONS: PackedStringArray = [
	"move_up", "move_down", "move_left", "move_right", "run", "interact", "secondary",
	"cancel", "notebook", "map", "pause", "zoom_in", "zoom_out", "photo_mode",
	"time_toggle", "time_slower", "time_faster",
]

const NEW_ACTIONS: PackedStringArray = ["debug_toggle", "tab_previous", "tab_next", "debug_panel_toggle"]

func test_all_card_actions_exist() -> void:
	for action in CARD_ACTIONS:
		assert_true(InputMap.has_action(action), "Missing action: %s" % action)

func test_all_card_actions_have_events() -> void:
	for action in CARD_ACTIONS:
		var events: Array = InputMap.action_get_events(action)
		assert_gt(events.size(), 0, "Action %s has no bound events" % action)

func test_new_actions_exist() -> void:
	for action in NEW_ACTIONS:
		assert_true(InputMap.has_action(action), "Missing action: %s" % action)

func test_debug_toggle_bound_to_f2_keyboard_only() -> void:
	var events: Array = InputMap.action_get_events("debug_toggle")
	assert_eq(events.size(), 1, "debug_toggle should have exactly one binding (F2 only)")
	var key_event: InputEventKey = events[0] as InputEventKey
	assert_not_null(key_event, "debug_toggle binding should be a keyboard event")
	assert_eq(key_event.physical_keycode, KEY_F2)

func test_debug_toggle_has_no_controller_binding() -> void:
	var events: Array = InputMap.action_get_events("debug_toggle")
	for event in events:
		assert_false(event is InputEventJoypadButton or event is InputEventJoypadMotion)

func test_debug_panel_toggle_bound_to_f1_keyboard_only() -> void:
	var events: Array = InputMap.action_get_events("debug_panel_toggle")
	assert_eq(events.size(), 1, "debug_panel_toggle should have exactly one binding (F1 only)")
	var key_event: InputEventKey = events[0] as InputEventKey
	assert_not_null(key_event, "debug_panel_toggle binding should be a keyboard event")
	assert_eq(key_event.physical_keycode, KEY_F1)

func test_debug_panel_toggle_is_distinct_from_debug_toggle() -> void:
	var panel_events: Array = InputMap.action_get_events("debug_panel_toggle")
	var overlay_events: Array = InputMap.action_get_events("debug_toggle")
	var panel_key: InputEventKey = panel_events[0] as InputEventKey
	var overlay_key: InputEventKey = overlay_events[0] as InputEventKey
	assert_ne(panel_key.physical_keycode, overlay_key.physical_keycode)
	assert_eq(overlay_key.physical_keycode, KEY_F2)

func test_tab_previous_bound_to_q_and_left_shoulder() -> void:
	var events: Array = InputMap.action_get_events("tab_previous")
	var has_q: bool = false
	var has_lb: bool = false
	for event in events:
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_Q:
			has_q = true
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER:
			has_lb = true
	assert_true(has_q, "tab_previous missing Q key binding")
	assert_true(has_lb, "tab_previous missing left shoulder binding")

func test_tab_next_bound_to_r_and_right_shoulder() -> void:
	var events: Array = InputMap.action_get_events("tab_next")
	var has_r: bool = false
	var has_rb: bool = false
	for event in events:
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_R:
			has_r = true
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER:
			has_rb = true
	assert_true(has_r, "tab_next missing R key binding")
	assert_true(has_rb, "tab_next missing right shoulder binding")
