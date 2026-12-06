extends TestCase
## UI09 e RNF03: toda ação existe e funciona no teclado e mouse e no controle.

const InputDeviceScript := preload("res://src/input/input_device.gd")


func test_every_action_has_at_least_one_binding() -> void:
	var scheme := InputScheme.build()
	assert_true(scheme.size() >= 20, "o esquema cobre as ações do UI09")
	for action: StringName in scheme:
		var events: Array = scheme[action]
		assert_false(events.is_empty(), "a ação %s tem pelo menos um comando" % action)


func test_actions_work_on_both_devices() -> void:
	var scheme := InputScheme.build()
	for action: StringName in scheme:
		if InputScheme.SINGLE_DEVICE_ACTIONS.has(action):
			continue
		var has_keyboard := false
		var has_gamepad := false
		var events: Array = scheme[action]
		for event: InputEvent in events:
			has_keyboard = has_keyboard or InputScheme.is_keyboard_mouse_event(event)
			has_gamepad = has_gamepad or InputScheme.is_gamepad_event(event)
		assert_true(has_keyboard, "a ação %s funciona no teclado ou mouse" % action)
		assert_true(has_gamepad, "a ação %s funciona no controle" % action)


func test_bindings_follow_the_control_table() -> void:
	var scheme := InputScheme.build()
	assert_eq(_first_key(scheme, InputScheme.DODGE), KEY_SPACE, "esquiva no Espaço")
	assert_eq(_first_key(scheme, InputScheme.CROUCH), KEY_C, "agachar no C")
	assert_eq(_first_key(scheme, InputScheme.WALK), KEY_ALT, "andar devagar no Alt")
	assert_eq(_first_key(scheme, InputScheme.INTERACT), KEY_E, "interagir no E")
	assert_eq(_first_button(scheme, InputScheme.DODGE), JOY_BUTTON_A, "esquiva no A")
	assert_eq(_first_button(scheme, InputScheme.CROUCH), JOY_BUTTON_B, "agachar no B")
	assert_eq(_first_button(scheme, InputScheme.ATTACK), JOY_BUTTON_X, "atacar no X")
	assert_eq(_first_button(scheme, InputScheme.INTERACT), JOY_BUTTON_Y, "interagir no Y")


func test_device_detection() -> void:
	var key := InputEventKey.new()
	assert_eq(
		InputDeviceScript.classify(key),
		InputDeviceScript.Device.KEYBOARD_MOUSE,
		"tecla é teclado e mouse"
	)
	var button := InputEventJoypadButton.new()
	assert_eq(
		InputDeviceScript.classify(button),
		InputDeviceScript.Device.GAMEPAD,
		"botão do controle é controle"
	)
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	assert_eq(InputDeviceScript.classify(drift), -1, "ruído do analógico não troca o dispositivo")
	var tilt := InputEventJoypadMotion.new()
	tilt.axis_value = -0.9
	assert_eq(
		InputDeviceScript.classify(tilt),
		InputDeviceScript.Device.GAMEPAD,
		"analógico inclinado é controle"
	)
	var still_mouse := InputEventMouseMotion.new()
	assert_eq(InputDeviceScript.classify(still_mouse), -1, "mouse parado não troca o dispositivo")


func _first_key(scheme: Dictionary, action: StringName) -> int:
	var events: Array = scheme[action]
	for event: InputEvent in events:
		if event is InputEventKey:
			return (event as InputEventKey).physical_keycode
	return -1


func _first_button(scheme: Dictionary, action: StringName) -> int:
	var events: Array = scheme[action]
	for event: InputEvent in events:
		if event is InputEventJoypadButton:
			return (event as InputEventJoypadButton).button_index
	return -1
