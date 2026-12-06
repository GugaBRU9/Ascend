class_name InteractionPrompt
extends Node2D
## Aviso de interação sobre o objeto ou a pessoa ao alcance (RF14.1): o botão de Interagir
## e o que ele faz. O nome do botão muda sozinho entre teclado e controle (UI08). Nas
## interações que pedem para segurar, uma barra mostra o tempo que falta (CB08).
##
## Só escuta o `Player`; nenhuma regra depende deste nó (RV02).

const FONT_SIZE: int = 13
## Altura do aviso acima do centro do alvo, em metros.
const HEIGHT_M: float = 1.0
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


## Texto do aviso na tela, ou vazio quando não há nada ao alcance.
func text() -> String:
	return _label.text if visible else ""


## Acompanha o alvo e redesenha a barra de segurar. O(1); só roda com um alvo ao alcance.
func _process(_delta: float) -> void:
	if not is_instance_valid(_target):
		_show(null)
		return
	global_position = _target.global_position
	# O texto de um alvo pode mudar com ele ao alcance (um companheiro que cai).
	_refresh_text()
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(_target) or _target.hold_time <= 0.0:
		return
	var progress := player.interact_progress()
	var origin := Vector2(-BAR_SIZE.x * 0.5, -GameConfig.to_px(HEIGHT_M) + BAR_GAP)
	draw_rect(Rect2(origin, BAR_SIZE), Palette.PANEL_BACKGROUND)
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * progress, BAR_SIZE.y)), Palette.TEXT)


func _show(target: Interactable) -> void:
	_target = target
	visible = target != null
	set_process(visible)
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
	_label.position = Vector2(-_label.size.x * 0.5, -GameConfig.to_px(HEIGHT_M) - _label.size.y)


func _on_focus_changed(interactable: Interactable) -> void:
	_show(interactable)


func _on_device_changed(_device: int) -> void:
	if visible and is_instance_valid(_target):
		_refresh_text()
