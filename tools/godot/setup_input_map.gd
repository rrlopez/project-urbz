extends SceneTree

func _key(physical_keycode: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical_keycode
	return ev

func _joy_button(button_index: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button_index
	return ev

func _joy_axis(axis: int, axis_value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = axis_value
	return ev

func _mouse_wheel(button_index: int) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button_index
	return ev

func _add_action(action_name: String, events: Array) -> void:
	var setting_path := "input/" + action_name
	ProjectSettings.set_setting(setting_path, {
		"deadzone": 0.5,
		"events": events,
	})

func _init() -> void:
	_add_action("move_up", [_key(KEY_W), _key(KEY_UP), _joy_button(JOY_BUTTON_DPAD_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add_action("move_down", [_key(KEY_S), _key(KEY_DOWN), _joy_button(JOY_BUTTON_DPAD_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add_action("move_left", [_key(KEY_A), _key(KEY_LEFT), _joy_button(JOY_BUTTON_DPAD_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)])
	_add_action("move_right", [_key(KEY_D), _key(KEY_RIGHT), _joy_button(JOY_BUTTON_DPAD_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)])
	_add_action("run", [_key(KEY_SHIFT), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add_action("interact", [_key(KEY_E), _key(KEY_ENTER), _joy_button(JOY_BUTTON_A)])
	_add_action("cancel", [_key(KEY_ESCAPE), _key(KEY_BACKSPACE), _joy_button(JOY_BUTTON_B)])
	_add_action("secondary", [_key(KEY_F), _joy_button(JOY_BUTTON_X)])
	_add_action("notebook", [_key(KEY_K), _key(KEY_TAB), _joy_button(JOY_BUTTON_Y)])
	_add_action("map", [_key(KEY_M), _joy_button(JOY_BUTTON_BACK)])
	_add_action("pause", [_key(KEY_ESCAPE), _joy_button(JOY_BUTTON_START)])
	_add_action("zoom_in", [_mouse_wheel(MOUSE_BUTTON_WHEEL_UP), _key(KEY_Z), _joy_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add_action("zoom_out", [_mouse_wheel(MOUSE_BUTTON_WHEEL_DOWN), _key(KEY_X), _joy_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_add_action("photo_mode", [_key(KEY_P), _joy_button(JOY_BUTTON_DPAD_DOWN)])
	_add_action("time_toggle", [_key(KEY_SPACE), _joy_button(JOY_BUTTON_DPAD_UP)])
	_add_action("time_slower", [_key(KEY_MINUS), _joy_button(JOY_BUTTON_DPAD_LEFT)])
	_add_action("time_faster", [_key(KEY_EQUAL), _joy_button(JOY_BUTTON_DPAD_RIGHT)])

	var err := ProjectSettings.save()
	if err != OK:
		print("SAVE_FAILED: ", err)
		quit(1)
		return
	print("INPUT_MAP_SAVED")
	quit(0)
