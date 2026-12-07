@tool
class_name Block
extends StaticBody2D
## Um bloco sólido do cenário, alinhado aos eixos: parede, móvel, carro, árvore ou grade
## (RF03.5). É a peça com que os lugares são montados à mão no editor: o retângulo aparece
## no editor e no jogo, com a cor do tipo.
##
## A colisão é criada ao entrar no jogo. Paredes e móveis altos tapam a visão; móveis
## baixos e grades, não.

enum Look { WALL, FURNITURE, LOW_FURNITURE, CAR, TREE, FENCE, RUBBLE, BUILDING }

const COLORS: Dictionary = {
	Look.WALL: Color("6b7280"),
	Look.FURNITURE: Color("7c5f45"),
	Look.LOW_FURNITURE: Color("8f7356"),
	Look.CAR: Color("4b6584"),
	Look.TREE: Color("2f6b3a"),
	Look.FENCE: Color("9aa3ad"),
	Look.RUBBLE: Color("80776b"),
	Look.BUILDING: Color("3f4652"),
}
## Tipos que deixam ver por cima.
const SEE_THROUGH: Array[Look] = [Look.LOW_FURNITURE, Look.FENCE]
const OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.35)

## Largura e altura, em metros, centradas no nó.
@export var size_m: Vector2 = Vector2(1.0, 1.0):
	set(value):
		size_m = value.max(Vector2(0.1, 0.1))
		queue_redraw()
@export var look: Look = Look.WALL:
	set(value):
		look = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = PhysicsLayers.WORLD
	if blocks_sight():
		collision_layer |= PhysicsLayers.SIGHT
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	add_child(collision)


func blocks_sight() -> bool:
	return not SEE_THROUGH.has(look)


## Desenhado uma vez; a engine guarda o resultado.
func _draw() -> void:
	var size_px := size_m * GameConfig.PX_PER_M
	var rect := Rect2(-size_px * 0.5, size_px)
	draw_rect(rect, COLORS.get(look, Palette.WALL) as Color)
	draw_rect(rect, OUTLINE, false, 1.0)
