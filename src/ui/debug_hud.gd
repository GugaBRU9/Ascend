class_name DebugHud
extends CanvasLayer
## Painel de depuração da sala de testes: mostra o estado do movimento em texto.
##
## Não é o HUD do jogo (UI01), que chega na etapa 5. Serve para conferir a olho os valores
## da etapa 1. F3 mostra e esconde.

const REFRESH_INTERVAL: float = 0.1
const KEYBOARD_HELP := "[WASD] mover  [Alt] andar  [C] agachar  [Espaço] esquiva  [F3] painel"
const GAMEPAD_HELP := "[Analógico] mover (pouco = andar)  [B] agachar  [A] esquiva"

@export var player: Player

var _label: Label
var _since_refresh: float = REFRESH_INTERVAL


func _ready() -> void:
	layer = 100
	_label = Label.new()
	_label.position = Vector2(16.0, 12.0)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)


## Atualiza o texto 10 vezes por segundo, não a cada quadro. O(1).
func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_since_refresh += delta
	if _since_refresh < REFRESH_INTERVAL:
		return
	_since_refresh = 0.0
	_label.text = _build_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputScheme.DEBUG_OVERLAY):
		visible = not visible


func _build_text() -> String:
	var lines := PackedStringArray()
	lines.append("Fragmentos · sala de testes da etapa 1")
	lines.append(
		"Modo: %s   Velocidade: %.1f m/s" % [MovementMode.label(player.mode), player.speed_m()]
	)
	(
		lines
		. append(
			(
				"Esquiva: %d de %d cargas   Invulnerável: %s"
				% [
					player.dodge_charges(),
					player.tuning.dodge_charges,
					"sim" if player.is_invulnerable() else "não",
				]
			)
		)
	)
	lines.append(
		(
			"Estado: %s   Dispositivo: %s"
			% [_state_label(player.state), InputDevice.label(InputDevice.current)]
		)
	)
	lines.append(GAMEPAD_HELP if InputDevice.is_gamepad() else KEYBOARD_HELP)
	return "\n".join(lines)


func _state_label(state: Player.State) -> String:
	match state:
		Player.State.DODGING:
			return "esquivando"
		Player.State.TRAVERSING:
			return "atravessando"
		_:
			return "normal"
