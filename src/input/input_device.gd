extends Node
## Guarda qual dispositivo o jogador usou por último: teclado e mouse, ou controle.
##
## Autoload `InputDevice`. Os avisos de botão na tela (UI08) e a direção do ataque (MV12)
## dependem disso.

signal device_changed(device: Device)

enum Device { KEYBOARD_MOUSE, GAMEPAD }

## Inclinação mínima do analógico para contar como uso do controle (evita ruído do eixo).
const AXIS_THRESHOLD: float = 0.5
## Movimento mínimo do mouse, em pixels por evento, para contar como uso do mouse.
const MOUSE_MOTION_THRESHOLD: float = 4.0

var current: Device = Device.KEYBOARD_MOUSE


func _enter_tree() -> void:
	# Continua acompanhando o dispositivo com o jogo pausado, dentro dos menus.
	process_mode = Node.PROCESS_MODE_ALWAYS


## O(1) por evento de entrada.
func _input(event: InputEvent) -> void:
	var detected := classify(event)
	if detected == -1 or detected == current:
		return
	current = Device.GAMEPAD if detected == Device.GAMEPAD else Device.KEYBOARD_MOUSE
	device_changed.emit(current)
	GameLog.info("input", "Dispositivo ativo: %s." % label(current))


func is_gamepad() -> bool:
	return current == Device.GAMEPAD


## Devolve o dispositivo de um evento, ou -1 se o evento não indica uso intencional.
static func classify(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return Device.KEYBOARD_MOUSE
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.relative.length() >= MOUSE_MOTION_THRESHOLD:
			return Device.KEYBOARD_MOUSE
		return -1
	if event is InputEventJoypadButton:
		return Device.GAMEPAD
	if event is InputEventJoypadMotion:
		var axis_motion := event as InputEventJoypadMotion
		if absf(axis_motion.axis_value) >= AXIS_THRESHOLD:
			return Device.GAMEPAD
		return -1
	return -1


static func label(device: Device) -> String:
	if device == Device.GAMEPAD:
		return "controle"
	return "teclado e mouse"
