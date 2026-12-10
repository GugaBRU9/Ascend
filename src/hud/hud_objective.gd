class_name HudObjective
extends Control
## Objetivo atual no HUD (UI01 e UI02): uma linha no canto superior esquerdo, por 4 s
## quando o objetivo muda, e de novo ao segurar o botão de Personagem, junto com uma seta
## em volta do protagonista apontando para o lugar do objetivo.
##
## O jogo não tem minimapa nem bússola fixa: a seta some 3 s depois que o botão é solto.

const CHANGE_TIME: float = 4.0
const PEEK_TIME: float = 3.0
## Fixo (no prólogo), um objetivo novo com lugar mostra a seta sozinho por este tempo.
const PINNED_ARROW_TIME: float = 4.0
const FONT_SIZE: int = 17
const MARGIN := Vector2(24.0, 20.0)
## Distância da seta ao protagonista, em pixels da tela.
const ARROW_DISTANCE: float = 70.0
const ARROW_SIZE: float = 14.0
## Com o objetivo a menos disto, em metros, a seta não aparece: o jogador já chegou.
const ARRIVED_M: float = 2.0
const PREFIX: String = "Objetivo: "

var player: Player
## Fixo: o texto fica na tela enquanto houver objetivo, sem sumir em 4 s, e um objetivo
## novo com lugar já mostra a seta por um instante. Usado no prólogo, onde o jogador ainda
## está aprendendo e não deve perder o que fazer.
var pinned: bool = false

var _label: Label
var _objective: Objective
var _text_rule: LingerVisibility = LingerVisibility.new(0.0)
var _arrow_rule: LingerVisibility = LingerVisibility.new(0.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.position = MARGIN
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", Palette.TEXT)
	_label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	_label.add_theme_constant_override("outline_size", 5)
	_label.visible = false
	add_child(_label)


## Troca o objetivo mostrado. Um objetivo novo aparece por 4 s; null esconde tudo.
func set_objective(objective: Objective) -> void:
	_objective = objective
	if objective == null:
		_text_rule.hide()
		_arrow_rule.hide()
		_label.visible = false
		queue_redraw()
		return
	_label.text = PREFIX + objective.text
	_text_rule.show_for(CHANGE_TIME)
	_label.visible = true
	if pinned and objective.has_target:
		_arrow_rule.show_for(PINNED_ARROW_TIME)


## Mostra o objetivo e a seta por 3 s. Chamado enquanto o botão de Personagem é segurado.
func peek() -> void:
	if _objective == null:
		return
	_text_rule.show_for(PEEK_TIME)
	_arrow_rule.show_for(PEEK_TIME)
	_label.visible = true


## Texto do objetivo na tela agora, sem o prefixo, ou vazio.
func shown_text() -> String:
	return _objective.text if _objective != null and _label.visible else ""


func is_arrow_shown() -> bool:
	return _arrow_rule.is_showing() and _has_far_target()


## O(1). A seta é redesenhada a cada quadro só enquanto aparece.
func tick(delta: float) -> void:
	var text_on := _text_rule.tick(delta, false) or pinned
	_label.visible = text_on and _objective != null
	var arrow_was_shown := _arrow_rule.is_showing()
	if _arrow_rule.tick(delta, false) or arrow_was_shown:
		queue_redraw()


func _draw() -> void:
	if not is_arrow_shown():
		return
	var to_target := _objective.target_m * GameConfig.PX_PER_M - player.global_position
	var direction := to_target.normalized()
	var on_screen := get_viewport().get_canvas_transform() * player.global_position
	var tip := on_screen + direction * (ARROW_DISTANCE + ARROW_SIZE)
	var side := direction.orthogonal() * ARROW_SIZE * 0.6
	var back := on_screen + direction * ARROW_DISTANCE
	var points := PackedVector2Array([tip, back + side, back - side])
	draw_colored_polygon(points, Palette.MENU_ACCENT)
	points.append(tip)
	draw_polyline(points, Palette.TEXT_OUTLINE, 1.5)


func _has_far_target() -> bool:
	if _objective == null or not _objective.has_target or not is_instance_valid(player):
		return false
	return player.position_m().distance_to(_objective.target_m) > ARRIVED_M
