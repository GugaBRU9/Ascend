@tool
class_name Ground
extends Node2D
## Um pedaço de chão de cor própria: um cômodo, uma calçada, uma rua, um gramado. Só
## aparência, sem colisão; desenhado atrás de tudo.

enum Look { FLOOR, TILE, WOOD, SIDEWALK, ASPHALT, GRASS, DIRT, CARPET }

const COLORS: Dictionary = {
	Look.FLOOR: Color("1d2026"),
	Look.TILE: Color("2a2f36"),
	Look.WOOD: Color("2c2620"),
	Look.SIDEWALK: Color("34373c"),
	Look.ASPHALT: Color("1b1c1f"),
	Look.GRASS: Color("1f2c20"),
	Look.DIRT: Color("2e2a22"),
	Look.CARPET: Color("2a2230"),
}

## Largura e altura, em metros, a partir do canto de cima à esquerda (o nó).
@export var size_m: Vector2 = Vector2(4.0, 4.0):
	set(value):
		size_m = value.max(Vector2(0.1, 0.1))
		queue_redraw()
@export var look: Look = Look.FLOOR:
	set(value):
		look = value
		queue_redraw()


func _init() -> void:
	z_index = -10


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size_m * GameConfig.PX_PER_M), COLORS.get(look) as Color)
