class_name InputGlyphs
extends RefCounted
## Pure text-only glyph lookup for an InputMap action, derived at runtime from the
## action's bound events (no icon/table file; see docs/wiki/open-questions.md D3).

## Returns a short display string (e.g. "E" or "A") for action_name on the given
## device (InputDeviceAutoload.Device). Falls back to "?" when no matching event
## is bound. device: 0 = keyboard/mouse, 1 = controller.
static func glyph_for(action_name: String, device: int) -> String:
	if not InputMap.has_action(action_name):
		return "?"
	var events: Array = InputMap.action_get_events(action_name)
	for event in events:
		if device == 0 and event is InputEventKey:
			var key_event: InputEventKey = event as InputEventKey
			var code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
			return OS.get_keycode_string(code)
		if device == 1 and event is InputEventJoypadButton:
			var button_event: InputEventJoypadButton = event as InputEventJoypadButton
			return _joy_button_name(button_event.button_index)
	return "?"

## Maps a JoyButton index to a generic face-button name (A/B/X/Y); unknown
## buttons return "Btn<index>".
static func _joy_button_name(button_index: int) -> String:
	match button_index:
		JOY_BUTTON_A:
			return "A"
		JOY_BUTTON_B:
			return "B"
		JOY_BUTTON_X:
			return "X"
		JOY_BUTTON_Y:
			return "Y"
		_:
			return "Btn%d" % button_index
