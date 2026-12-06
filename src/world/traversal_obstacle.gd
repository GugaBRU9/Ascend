class_name TraversalObstacle
extends StaticBody2D
## Obstáculo que o personagem atravessa sem botão extra (MV08).
##
## É um retângulo sólido, alinhado aos eixos. Conforme o tipo, o personagem pula por cima
## (VAULT), passa por baixo (CRAWL) ou escala (CLIMB). Este nó só define a colisão e as
## regras; a aparência fica em um nó filho separado (RV02).

@export var kind: MovementTuning.Traversal = MovementTuning.Traversal.VAULT
## Largura e altura do obstáculo, em metros.
@export var size_m: Vector2 = Vector2(2.0, 0.6)


func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	if blocks_sight():
		collision_layer |= PhysicsLayers.SIGHT
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	add_child(collision)


## Uma mureta baixa deixa ver por cima; os outros obstáculos tapam a visão.
func blocks_sight() -> bool:
	return kind != MovementTuning.Traversal.VAULT


## Diz se o personagem pode atravessar neste modo de movimento.
## Pular exige corrida; passar por baixo vale em qualquer modo; escalar não vale agachado.
func allows(mode: MovementMode.Mode) -> bool:
	match kind:
		MovementTuning.Traversal.VAULT:
			return mode == MovementMode.Mode.RUN
		MovementTuning.Traversal.CLIMB:
			return mode != MovementMode.Mode.CROUCH
		_:
			return true


## Espessura do obstáculo, em pixels, ao longo de um eixo unitário (horizontal ou vertical).
func depth_along(axis: Vector2) -> float:
	var size_px := size_m * GameConfig.PX_PER_M
	return absf(axis.x) * size_px.x + absf(axis.y) * size_px.y
