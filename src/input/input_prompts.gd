class_name InputPrompts
extends RefCounted
## Nome do botão de cada ação, para os avisos na tela (UI08): muda conforme o dispositivo
## em uso, teclado e mouse ou controle.
##
## Lê a mesma tabela do `InputScheme`, então um botão trocado lá muda os avisos sozinho.

const KEY_NAMES: Dictionary = {
	KEY_SPACE: "Espaço",
	KEY_ESCAPE: "Esc",
	KEY_ALT: "Alt",
	KEY_TAB: "Tab",
}
const MOUSE_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: "Mouse esq.",
	MOUSE_BUTTON_RIGHT: "Mouse dir.",
	MOUSE_BUTTON_MIDDLE: "Mouse meio",
}
const BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_UP: "Direcional cima",
	JOY_BUTTON_DPAD_RIGHT: "Direcional direita",
	JOY_BUTTON_DPAD_DOWN: "Direcional baixo",
	JOY_BUTTON_DPAD_LEFT: "Direcional esquerda",
}
const STICK_NAME: String = "Analógico"
## As direções na ordem em que as teclas aparecem no aviso de andar (WASD).
const MOVE_ACTIONS: Array[StringName] = [
	InputScheme.MOVE_UP, InputScheme.MOVE_LEFT, InputScheme.MOVE_DOWN, InputScheme.MOVE_RIGHT
]

static var _scheme: Dictionary = {}


## Nome do botão da ação no dispositivo dado, ou vazio se a ação não existe nele.
## O(e), com e o número de botões da ação (um ou dois).
static func label(action: StringName, gamepad: bool) -> String:
	if _scheme.is_empty():
		_scheme = InputScheme.build()
	var events: Array = _scheme.get(action, [])
	for event: InputEvent in events:
		if gamepad != InputScheme.is_gamepad_event(event):
			continue
		return _event_label(event)
	return ""


## Aviso completo de uma ação, como "[E] Falar". Sem botão no dispositivo, só o texto.
static func hint(action: StringName, text: String, gamepad: bool) -> String:
	var button := label(action, gamepad)
	if button.is_empty():
		return text
	return "[%s] %s" % [button, text]


## Aviso de andar, como "[WASD] mover": as quatro teclas de direção juntas no teclado, ou o
## analógico no controle.
static func move_hint(text: String, gamepad: bool) -> String:
	if gamepad:
		return hint(InputScheme.MOVE_UP, text, true)
	var keys := ""
	for action: StringName in MOVE_ACTIONS:
		keys += label(action, false)
	return "[%s] %s" % [keys, text] if not keys.is_empty() else text


## Aviso de abrir o mapa: "[M] mapa" no teclado; no controle, que não tem botão só para
## o mapa, o botão de Personagem e a aba Mapa.
static func map_hint(text: String, gamepad: bool) -> String:
	if label(InputScheme.MAP, gamepad).is_empty():
		return hint(InputScheme.CHARACTER, "Personagem > Mapa: %s" % text, gamepad)
	return hint(InputScheme.MAP, "mapa: %s" % text, gamepad)


static func _event_label(event: InputEvent) -> String:
	if event is InputEventKey:
		var keycode := (event as InputEventKey).physical_keycode
		return KEY_NAMES.get(keycode, OS.get_keycode_string(keycode))
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get((event as InputEventMouseButton).button_index, "Mouse")
	if event is InputEventJoypadButton:
		return BUTTON_NAMES.get((event as InputEventJoypadButton).button_index, "Botão")
	if event is InputEventJoypadMotion:
		return STICK_NAME
	return ""
