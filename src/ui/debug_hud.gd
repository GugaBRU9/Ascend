class_name DebugHud
extends CanvasLayer
## Painel de depuração da sala de testes: mostra o estado do movimento e do combate em
## texto.
##
## Não é o HUD do jogo (UI01), que é o `GameHud`. Serve para conferir a olho os valores
## das etapas já feitas. Começa escondido, para a tela ficar limpa; F3 mostra e esconde.

const REFRESH_INTERVAL: float = 0.1
const KEYBOARD_HELP := "[WASD] mover  [Alt] andar  [C] agachar  [Espaço] esquiva  [F3] painel"
const KEYBOARD_COMBAT_HELP := "[Mouse esq.] golpe (até 3)  segure: carregado  [E] interagir"
const KEYBOARD_PARTY_HELP := "[E] perto de alguém: falar  segure [E]: levantar quem caiu"
const GAMEPAD_HELP := "[Analógico] mover (pouco = andar)  [B] agachar  [A] esquiva"
const GAMEPAD_COMBAT_HELP := "[X] golpe (até 3)  segure: carregado  [Y] interagir"
const GAMEPAD_PARTY_HELP := "[Y] perto de alguém: falar  segure [Y]: levantar quem caiu"

@export var player: Player
@export var enemy_field: EnemyField
@export var party: Party

var _label: Label
var _panel: PanelContainer
var _since_refresh: float = REFRESH_INTERVAL


func _ready() -> void:
	layer = 100
	visible = false
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fundo escuro, para o texto continuar legível por cima do cenário.
	var background := StyleBoxFlat.new()
	background.bg_color = Palette.PANEL_BACKGROUND
	background.set_content_margin_all(10.0)
	background.set_corner_radius_all(4)
	_panel = PanelContainer.new()
	_panel.position = Vector2(8.0, 8.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", background)
	_panel.add_child(_label)
	add_child(_panel)


## Atualiza o texto 10 vezes por segundo, não a cada quadro. O(1).
func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_since_refresh += delta
	if _since_refresh < REFRESH_INTERVAL:
		return
	_since_refresh = 0.0
	_label.text = _build_text()
	# O painel acompanha o tamanho do texto, inclusive quando ele encolhe.
	_panel.reset_size()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputScheme.DEBUG_OVERLAY):
		visible = not visible


func _build_text() -> String:
	var lines := PackedStringArray()
	lines.append("Fragmentos · sala de testes")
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
	lines.append(
		(
			"Vida: %d de %d   Ataque: %s"
			% [roundi(player.health.current), roundi(player.health.max_health()), _attack_label()]
		)
	)
	if enemy_field != null:
		lines.append(
			(
				"Infectados vivos: %d   Atrás de você: %d"
				% [enemy_field.alive_count(), enemy_field.hunting_positions().size()]
			)
		)
	lines.append("Barulho dos passos: %s" % _noise_label())
	if party != null and not party.members().is_empty():
		lines.append("Grupo: %s" % _party_label())
	lines.append(GAMEPAD_HELP if InputDevice.is_gamepad() else KEYBOARD_HELP)
	lines.append(GAMEPAD_COMBAT_HELP if InputDevice.is_gamepad() else KEYBOARD_COMBAT_HELP)
	if party != null:
		lines.append(GAMEPAD_PARTY_HELP if InputDevice.is_gamepad() else KEYBOARD_PARTY_HELP)
	return "\n".join(lines)


# Vida de cada companheiro, ou "no chão" para quem caiu. O(n), com n no máximo 3.
func _party_label() -> String:
	var parts := PackedStringArray()
	for companion: Companion in party.members():
		if companion.is_downed():
			parts.append("%s no chão" % companion.data.display_name)
			continue
		var health := companion.brain.health
		parts.append(
			(
				"%s %d de %d"
				% [companion.data.display_name, roundi(health.current), roundi(health.max_health())]
			)
		)
	return "   ".join(parts)


func _noise_label() -> String:
	var radius := player.noise.movement_radius(player.mode)
	if radius <= 0.0:
		return "silêncio"
	return "%d m" % roundi(radius)


func _attack_label() -> String:
	if player.is_charged_strike():
		return "golpe carregado"
	match player.attack_state():
		AttackModel.State.WINDUP, AttackModel.State.RECOVERY:
			return "golpe %d" % (player.combo_index() + 1)
		AttackModel.State.CHARGING:
			return "carregando %d%%" % roundi(player.charge_ratio() * 100.0)
		_:
			return "pronto"


func _state_label(state: Player.State) -> String:
	match state:
		Player.State.DODGING:
			return "esquivando"
		Player.State.TRAVERSING:
			return "atravessando"
		Player.State.DEAD:
			return "morto"
		_:
			return "normal"
