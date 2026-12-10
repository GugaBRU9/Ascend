class_name PlaceMap
extends RefCounted
## O retrato de um lugar para a aba Mapa (UI03): o chão, as paredes e os prédios, os nomes
## escritos no cenário, os pontos de descanso já descobertos, o objetivo e o protagonista.
## Tudo em metros, com a origem no canto de cima à esquerda do lugar.
##
## Não há minimapa no jogo (UI02): este retrato só é montado ao abrir a aba. Quem monta é o
## lugar (`GameLevel.place_map`); este arquivo só guarda os dados, sem depender de nó.

var place_name: String = ""
var size_m: Vector2 = Vector2.ZERO
var areas: Array[Rect2] = []
var area_colors: PackedColorArray = PackedColorArray()
var walls: Array[Rect2] = []
var wall_colors: PackedColorArray = PackedColorArray()
var labels: PackedStringArray = PackedStringArray()
var label_positions: PackedVector2Array = PackedVector2Array()
var rest_names: PackedStringArray = PackedStringArray()
var rest_positions: PackedVector2Array = PackedVector2Array()
var player_m: Vector2 = Vector2.ZERO
var has_objective: bool = false
var objective_m: Vector2 = Vector2.ZERO


## Um pedaço de chão (cômodo, rua, praça).
func add_area(rect_m: Rect2, color: Color) -> void:
	areas.append(rect_m)
	area_colors.append(color)


## Uma parede, um prédio ou um móvel grande.
func add_wall(rect_m: Rect2, color: Color) -> void:
	walls.append(rect_m)
	wall_colors.append(color)


## Um nome escrito no cenário ("Praça", "Escola").
func add_label(text: String, at_m: Vector2) -> void:
	labels.append(text)
	label_positions.append(at_m)


## Um ponto de descanso descoberto.
func add_rest_point(point_name: String, at_m: Vector2) -> void:
	rest_names.append(point_name)
	rest_positions.append(at_m)


func set_objective(at_m: Vector2) -> void:
	has_objective = true
	objective_m = at_m


## Uma cópia só com a parte que não muda enquanto o jogador está no lugar (chão, paredes e
## nomes), para o lugar guardar e não percorrer a cena a cada abertura da aba.
func layout_copy() -> PlaceMap:
	var copy := PlaceMap.new()
	copy.place_name = place_name
	copy.size_m = size_m
	copy.areas = areas.duplicate()
	copy.area_colors = area_colors.duplicate()
	copy.walls = walls.duplicate()
	copy.wall_colors = wall_colors.duplicate()
	copy.labels = labels.duplicate()
	copy.label_positions = label_positions.duplicate()
	return copy
