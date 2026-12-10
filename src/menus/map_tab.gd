class_name MapTab
extends Control
## O desenho da aba Mapa (UI03): o lugar atual visto de cima, inteiro na área da aba, com os
## pontos de descanso descobertos (losango e nome), o objetivo (anel) e o protagonista
## (ponto claro). Só desenha; o texto da aba fica no `CharacterMenu`.
##
## As marcas têm forma própria, para não depender só da cor (RV05).

const MAP_SIZE := Vector2(860.0, 220.0)
const PADDING: float = 8.0
const LABEL_SIZE: int = 11
const MARK_SIZE: float = 7.0
const BACKGROUND := Color(0.06, 0.07, 0.08, 0.9)
const WALL_ALPHA: float = 0.9

var _map: PlaceMap


func _init() -> void:
	custom_minimum_size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Troca o retrato desenhado; nulo apaga.
func show_map(map: PlaceMap) -> void:
	_map = map
	queue_redraw()


func map() -> PlaceMap:
	return _map


## Onde um ponto em metros cai na aba, em pixels, com o lugar inteiro cabendo nela.
func to_tab(point_m: Vector2) -> Vector2:
	if _map == null or _map.size_m.x <= 0.0 or _map.size_m.y <= 0.0:
		return Vector2.ZERO
	var room := size - Vector2(PADDING, PADDING) * 2.0
	var scale_m := minf(room.x / _map.size_m.x, room.y / _map.size_m.y)
	var drawn := _map.size_m * scale_m
	var corner := (size - drawn) / 2.0
	return corner + point_m * scale_m


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	if _map == null or _map.size_m.x <= 0.0 or _map.size_m.y <= 0.0:
		return
	for index: int in _map.areas.size():
		draw_rect(_rect(_map.areas[index]), _map.area_colors[index])
	for index: int in _map.walls.size():
		draw_rect(_rect(_map.walls[index]), Color(_map.wall_colors[index], WALL_ALPHA))
	var font := get_theme_default_font()
	for index: int in _map.labels.size():
		var at := to_tab(_map.label_positions[index]) + Vector2(0.0, LABEL_SIZE)
		draw_string(font, at, _map.labels[index], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE)
	for index: int in _map.rest_names.size():
		var at := to_tab(_map.rest_positions[index])
		_diamond(at, Palette.MENU_ACCENT)
		var name_at := at + Vector2(MARK_SIZE + 3.0, LABEL_SIZE / 2.0)
		draw_string(
			font, name_at, _map.rest_names[index], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE
		)
	if _map.has_objective:
		draw_arc(to_tab(_map.objective_m), MARK_SIZE + 2.0, 0.0, TAU, 20, Palette.MENU_ACCENT, 2.0)
	draw_circle(to_tab(_map.player_m), MARK_SIZE * 0.6, Palette.TEXT)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.TEXT_OUTLINE, false, 1.0)


func _rect(rect_m: Rect2) -> Rect2:
	var start := to_tab(rect_m.position)
	return Rect2(start, to_tab(rect_m.end) - start)


func _diamond(at: Vector2, color: Color) -> void:
	var points := PackedVector2Array(
		[
			at + Vector2(0.0, -MARK_SIZE),
			at + Vector2(MARK_SIZE, 0.0),
			at + Vector2(0.0, MARK_SIZE),
			at + Vector2(-MARK_SIZE, 0.0),
		]
	)
	draw_colored_polygon(points, color)
