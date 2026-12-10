@tool
class_name PlaceholderRect
extends Node2D
## Arte provisória (RV01): um retângulo colorido centrado no nó, com contorno opcional.
##
## Quando a arte final chegar, basta trocar este nó por um sprite; nenhuma regra depende
## dele (RV02).

@export var size_px: Vector2 = Vector2(32.0, 32.0)
@export var color: Color = Color.WHITE
@export var outline: Color = Color(0.0, 0.0, 0.0, 0.0)
@export var outline_width: float = 2.0


## Desenhado uma vez; a engine guarda o resultado e só redesenha se `queue_redraw` for chamado.
func _draw() -> void:
	var rect := Rect2(-size_px / 2.0, size_px)
	draw_rect(rect, color)
	if outline.a > 0.0:
		draw_rect(rect, outline, false, outline_width)
