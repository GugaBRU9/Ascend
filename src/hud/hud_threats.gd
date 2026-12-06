class_name HudThreats
extends Control
## Alerta de ameaça do HUD (UI01): uma seta na borda da tela, na direção de cada infectado
## que persegue o jogador de fora da tela.
##
## A conta é do `ThreatCompass`; aqui só se desenha. O `GameHud` entrega as posições 10
## vezes por segundo.

const MARGIN: float = 26.0
const SIZE: float = 13.0

var _directions: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Recebe onde estão, no mundo, os infectados que perseguem o grupo. O(n).
func set_hunters(positions: PackedVector2Array) -> void:
	var directions := PackedVector2Array()
	if not positions.is_empty() and is_inside_tree():
		var to_world := get_viewport().get_canvas_transform().affine_inverse()
		var view := to_world * Rect2(Vector2.ZERO, get_viewport_rect().size)
		directions = ThreatCompass.directions(view, positions)
	if directions == _directions:
		return
	_directions = directions
	queue_redraw()


## Quantas setas estão na tela agora.
func count() -> int:
	return _directions.size()


## O(s), com s setores com ameaça (no máximo 12).
func _draw() -> void:
	for direction: Vector2 in _directions:
		var tip := ThreatCompass.edge_point(size, direction, MARGIN)
		var side := direction.orthogonal() * SIZE * 0.7
		var back := tip - direction * SIZE * 1.4
		var points := PackedVector2Array([tip, back + side, back - side])
		draw_colored_polygon(points, Palette.ENEMY)
		points.append(tip)
		draw_polyline(points, Palette.TEXT, 1.5)
