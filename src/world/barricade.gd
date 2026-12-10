@tool
class_name Barricade
extends Node2D
## Barricada diante de uma porta ou janela (SB10): a área onde os móveis pesados contam.
##
## Cada móvel cujo centro está dentro da área soma o peso dele. Com o peso pedido, a
## barricada fica pronta; ela aguenta os infectados por um tempo proporcional ao peso, e
## tirar um móvel de lá a desfaz. Enquanto não está pronta, a área aparece tracejada no
## chão.

signal completed
signal undone

const OUTLINE := Color(0.92, 0.8, 0.45, 0.8)
const DASH_PX: float = 8.0

## Largura e altura da área, em metros.
@export var size_m: Vector2 = Vector2(3.0, 2.0):
	set(value):
		size_m = value
		queue_redraw()
## O peso somado que deixa a barricada pronta.
@export_range(1, 50) var required_weight: int = 4
## Quantos segundos cada ponto de peso aguenta contra os infectados.
@export var seconds_per_weight: float = 20.0

var _furniture: Array[PushableFurniture] = []
var _complete: bool = false


## Passa a contar o móvel; a barricada confere de novo a cada vez que ele se move.
func watch(furniture: PushableFurniture) -> void:
	if furniture == null or _furniture.has(furniture):
		return
	_furniture.append(furniture)
	furniture.moved.connect(_refresh)
	_refresh()


## O peso dos móveis dentro da área. O(f), f móveis vigiados.
func weight() -> int:
	var area := _area_px()
	var total := 0
	for furniture: PushableFurniture in _furniture:
		if is_instance_valid(furniture) and area.has_point(furniture.global_position):
			total += furniture.weight
	return total


## Os móveis que estão dentro da área agora.
func pieces_inside() -> Array[PushableFurniture]:
	var area := _area_px()
	var inside: Array[PushableFurniture] = []
	for furniture: PushableFurniture in _furniture:
		if is_instance_valid(furniture) and area.has_point(furniture.global_position):
			inside.append(furniture)
	return inside


func is_complete() -> bool:
	return _complete


## Por quanto tempo, em segundos, a barricada aguenta os infectados com o peso de agora.
func hold_time() -> float:
	return weight() * maxf(seconds_per_weight, 0.0)


func _refresh() -> void:
	var ready_now := weight() >= required_weight
	if ready_now == _complete:
		return
	_complete = ready_now
	queue_redraw()
	if _complete:
		completed.emit()
	else:
		undone.emit()


func _area_px() -> Rect2:
	var size_px := size_m * GameConfig.PX_PER_M
	return Rect2(global_position - size_px / 2.0, size_px)


func _draw() -> void:
	if _complete:
		return
	var size_px := size_m * GameConfig.PX_PER_M
	var corners := [
		-size_px / 2.0,
		Vector2(size_px.x, -size_px.y) / 2.0,
		size_px / 2.0,
		Vector2(-size_px.x, size_px.y) / 2.0,
	]
	for index: int in corners.size():
		var start: Vector2 = corners[index]
		var end: Vector2 = corners[(index + 1) % corners.size()]
		draw_dashed_line(start, end, OUTLINE, 2.0, DASH_PX)
