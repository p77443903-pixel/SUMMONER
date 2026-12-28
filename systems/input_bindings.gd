extends Node
## Registers default keyboard and mouse actions cleanly at startup.
## Mobile touch controls drive the same Player and Camera methods directly.


func _enter_tree() -> void:
	ensure_actions()


func ensure_actions() -> void:
	_add_key_action(&"move_forward", [KEY_W, KEY_UP])
	_add_key_action(&"move_back", [KEY_S, KEY_DOWN])
	_add_key_action(&"move_left", [KEY_A, KEY_LEFT])
	_add_key_action(&"move_right", [KEY_D, KEY_RIGHT])
	_add_key_action(&"jump", [KEY_SPACE])
	_add_key_action(&"run", [KEY_SHIFT])
	_add_key_action(&"attack", [KEY_J, KEY_F])
	_add_mouse_button_action(&"attack", MOUSE_BUTTON_LEFT)
	_add_key_action(&"camera_left", [KEY_Q])
	_add_key_action(&"camera_right", [KEY_E])
	_add_key_action(&"reset_arena", [KEY_R])
	_add_key_action(&"interact", [KEY_X, KEY_ENTER])
	_add_key_action(&"dash", [KEY_SHIFT, KEY_K])
	_add_key_action(&"skill_1", [KEY_1, KEY_U])
	_add_key_action(&"skill_2", [KEY_2, KEY_I])
	_add_key_action(&"skill_ult", [KEY_3, KEY_O])
	_add_key_action(&"toggle_map", [KEY_M])


func _add_key_action(action_name: StringName, keycodes: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for code: int in keycodes:
		if not _has_key_event(action_name, code):
			var ev := InputEventKey.new()
			ev.physical_keycode = code as Key
			ev.keycode = code as Key
			InputMap.action_add_event(action_name, ev)


func _add_mouse_button_action(action_name: StringName, button_index: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventMouseButton and (existing as InputEventMouseButton).button_index == button_index:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button_index
	InputMap.action_add_event(action_name, ev)


func _has_key_event(action_name: StringName, keycode: int) -> bool:
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventKey:
			var key_ev := existing as InputEventKey
			if key_ev.physical_keycode == keycode or key_ev.keycode == keycode:
				return true
	return false
