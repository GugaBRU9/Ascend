class_name InputScheme
extends RefCounted
## Esquema de controles do jogo (UI09): o nome de cada ação e as teclas e botões dela.
##
## É a única fonte do esquema. `InputSetup` registra estas ações na engine ao iniciar, e a
## tela de Opções > Controles vai ler a mesma tabela.

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"
const WALK := &"walk"
const CROUCH := &"crouch"
const DODGE := &"dodge"
const ATTACK := &"attack"
const INTERACT := &"interact"
const ABILITY_1 := &"ability_1"
const ABILITY_2 := &"ability_2"
const QUICK_1 := &"quick_1"
const QUICK_2 := &"quick_2"
const QUICK_3 := &"quick_3"
const QUICK_4 := &"quick_4"
const CHARACTER := &"character"
const MAP := &"map"
const PAUSE := &"pause"
const MENU_TAB_PREVIOUS := &"menu_tab_previous"
const MENU_TAB_NEXT := &"menu_tab_next"
const DEBUG_OVERLAY := &"debug_overlay"

## Os atalhos de item rápido, na ordem dos números 1 a 4.
const QUICK_ITEMS: Array[StringName] = [QUICK_1, QUICK_2, QUICK_3, QUICK_4]

## Zona morta dos analógicos, igual para todas as ações.
const STICK_DEADZONE: float = 0.2

## Ações que o UI09 define só para um dos dispositivos:
## andar devagar no controle é inclinar pouco o analógico, e o mapa direto é só do teclado.
const SINGLE_DEVICE_ACTIONS: Array[StringName] = [WALK, MAP, DEBUG_OVERLAY]


## Devolve o esquema completo: nome da ação -> lista de `InputEvent`.
## Confirmar e Voltar nos menus usam as ações padrão da engine (`ui_accept` e `ui_cancel`).
static func build() -> Dictionary:
	return {
		MOVE_LEFT: [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)],
		MOVE_RIGHT: [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)],
		MOVE_UP: [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)],
		MOVE_DOWN: [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)],
		WALK: [_key(KEY_ALT)],
		CROUCH: [_key(KEY_C), _button(JOY_BUTTON_B)],
		DODGE: [_key(KEY_SPACE), _button(JOY_BUTTON_A)],
		ATTACK: [_mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_X)],
		INTERACT: [_key(KEY_E), _button(JOY_BUTTON_Y)],
		ABILITY_1: [_key(KEY_Q), _button(JOY_BUTTON_LEFT_SHOULDER)],
		ABILITY_2: [_key(KEY_F), _button(JOY_BUTTON_RIGHT_SHOULDER)],
		QUICK_1: [_key(KEY_1), _button(JOY_BUTTON_DPAD_UP)],
		QUICK_2: [_key(KEY_2), _button(JOY_BUTTON_DPAD_RIGHT)],
		QUICK_3: [_key(KEY_3), _button(JOY_BUTTON_DPAD_DOWN)],
		QUICK_4: [_key(KEY_4), _button(JOY_BUTTON_DPAD_LEFT)],
		CHARACTER: [_key(KEY_TAB), _button(JOY_BUTTON_BACK)],
		MAP: [_key(KEY_M)],
		PAUSE: [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)],
		MENU_TAB_PREVIOUS: [_key(KEY_Q), _button(JOY_BUTTON_LEFT_SHOULDER)],
		MENU_TAB_NEXT: [_key(KEY_E), _button(JOY_BUTTON_RIGHT_SHOULDER)],
		DEBUG_OVERLAY: [_key(KEY_F3)],
	}


## Diz se o evento vem de teclado ou mouse.
static func is_keyboard_mouse_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouse


## Diz se o evento vem de um controle.
static func is_gamepad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


# Tecla pela posição física, para WASD funcionar em qualquer layout de teclado.
static func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	return event


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event


static func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


static func _axis(axis: JoyAxis, direction: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	return event
