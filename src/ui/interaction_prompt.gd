class_name InteractionPrompt
extends Node2D
## Aviso de interação sobre o objeto ou a pessoa ao alcance (RF14.1): o botão de Interagir
## e o que ele faz. O nome do botão muda sozinho entre teclado e controle (UI08). Nas
## interações que pedem para segurar, uma barra mostra o tempo que falta (CB08). O texto tem
## um fundo escuro, para ser lido sobre letreiros do cenário, e sobe acima dos balões de
## fala que ocupam o lugar dele. Com o jogo pausado (um diálogo ou um menu aberto) ou
## numa cena sem controle, some.
##
## Só escuta o `Player`; nenhuma regra depende deste nó (RV02).

const FONT_SIZE: int = 13
## Altura do aviso acima do centro do alvo, em metros.
const HEIGHT_M: float = 1.0
## Espaço entre o aviso e um balão de fala embaixo dele, em pixels.
const BUBBLE_GAP_PX: float = 4.0
## Quantos balões o aviso pode pular para cima, no máximo.
const MAX_STACK: int = 4
## Folga do fundo em volta do texto, em pixels.
const BACKGROUND_PADDING := Vector2(5.0, 1.0)
const BAR_SIZE := Vector2(64.0, 5.0)
const BAR_GAP: float = 4.0

@export var player: Player

var _label: Label
var _target: Interactable
# O que o aviso mostra agora, para o texto só ser montado de novo quando algo muda.
var _shown_prompt: String = ""
var _shown_hold: bool = false
var _shown_gamepad: bool = false


func _ready() -> void:
	z_index = 60
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	visible = false
	if player == null:
		GameLog.error("ui", "InteractionPrompt sem protagonista: o aviso não aparece.")
		set_process(false)
		return
	player.focus_changed.connect(_on_focus_changed)
	InputDevice.device_changed.connect(_on_device_changed)
	GamePause.changed.connect(_on_pause_changed)


## Texto do aviso na tela, ou vazio quando não há nada ao alcance.
func text() -> String:
	return _label.text if _is_shown() else ""


## Acompanha o alvo e redesenha a barra de segurar. O(MAX_STACK · b) nos balões na tela,
## que são poucos; só roda com um alvo ao alcance.
func _process(_delta: float) -> void:
	if not is_instance_valid(_target):
		_show(null)
		return
	global_position = _target.global_position
	_label.visible = _is_shown()
	# O texto de um alvo pode mudar com ele ao alcance (um companheiro que cai).
	_refresh_text()
	_place_label()
	queue_redraw()


func _draw() -> void:
	if not _is_shown() or _label.text.is_empty():
		return
	var back := Rect2(_label.position - BACKGROUND_PADDING, _label.size + BACKGROUND_PADDING * 2.0)
	draw_rect(back, Palette.PANEL_BACKGROUND)
	if player == null or not is_instance_valid(_target) or _target.hold_time <= 0.0:
		return
	var progress := player.interact_progress()
	var origin := Vector2(-BAR_SIZE.x * 0.5, _label.position.y + _label.size.y + BAR_GAP)
	draw_rect(Rect2(origin, BAR_SIZE), Palette.PANEL_BACKGROUND)
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * progress, BAR_SIZE.y)), Palette.TEXT)


func _show(target: Interactable) -> void:
	_target = target
	visible = target != null
	set_process(visible)
	_label.visible = _is_shown()
	if visible:
		global_position = target.global_position
		_shown_prompt = ""
		_refresh_text()
	queue_redraw()


func _refresh_text() -> void:
	var hold := _target.hold_time > 0.0
	var gamepad := InputDevice.is_gamepad()
	if _target.prompt == _shown_prompt and hold == _shown_hold and gamepad == _shown_gamepad:
		return
	_shown_prompt = _target.prompt
	_shown_hold = hold
	_shown_gamepad = gamepad
	var action_text := "segure: %s" % _shown_prompt if hold else _shown_prompt
	_label.text = InputPrompts.hint(InputScheme.INTERACT, action_text, gamepad)
	_label.reset_size()
	_place_label()


# Acima do alvo e do protagonista, o que estiver mais alto (quem está acima de uma escada
# ficaria embaixo do aviso); se um balão de fala está ali, acima do balão. O aviso fica
# perto do alvo e não cobre quem está embaixo dele.
func _place_label() -> void:
	var base := 0.0
	if is_instance_valid(player):
		base = minf(base, player.global_position.y - global_position.y)
	_label.position = Vector2(
		-_label.size.x * 0.5, base - GameConfig.to_px(HEIGHT_M) - _label.size.y
	)
	if not is_inside_tree():
		return
	for _step: int in MAX_STACK:
		var mine := Rect2(global_position + _label.position, _label.size)
		var bubble := SpeechBubble.overlapping_rect(get_tree(), mine.grow(BACKGROUND_PADDING.x))
		if not bubble.has_area():
			return
		var top := bubble.position.y - BUBBLE_GAP_PX - BACKGROUND_PADDING.y - _label.size.y
		_label.position.y = top - global_position.y


# Visível, com um alvo, sem diálogo ou menu por cima e com o protagonista no controle.
func _is_shown() -> bool:
	var in_control := not is_instance_valid(player) or player.controls_enabled
	return visible and in_control and not GamePause.is_paused()


func _on_pause_changed(_paused: bool) -> void:
	_label.visible = _is_shown()
	queue_redraw()


func _on_focus_changed(interactable: Interactable) -> void:
	_show(interactable)


func _on_device_changed(_device: int) -> void:
	if visible and is_instance_valid(_target):
		_refresh_text()
