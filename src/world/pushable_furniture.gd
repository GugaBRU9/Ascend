class_name PushableFurniture
extends CharacterBody2D
## Móvel pesado (sofá, mesa, geladeira) que o protagonista empurra devagar (MV09) para
## montar uma barricada (SB10).
##
## Quem empurra é o jogador: segurando a direção contra o móvel, ele anda na velocidade de
## empurrar e leva o móvel junto, só ao longo de um eixo. Cada companheiro por perto ajuda,
## somando velocidade. O móvel para nas paredes e nos outros móveis. A aparência fica num
## nó filho (RV02).

## Emitido quando o móvel sai do lugar.
signal moved

## Largura e altura, em metros.
@export var size_m: Vector2 = Vector2(1.0, 1.0)
## Quanto o móvel conta numa barricada (SB10): quanto mais pesado, mais tempo ela aguenta.
@export_range(1, 10) var weight: int = 2
## Até que distância, em metros, um companheiro conta como ajuda.
@export var help_radius_m: float = 2.5
## Móvel alto (a geladeira) tapa a visão; um baixo (o sofá) deixa ver por cima.
@export var blocks_sight: bool = false

## Conta quem ajuda: recebe o centro e o raio, em metros, e devolve quantos companheiros
## de pé estão ali (o `GameLevel` liga ao `Party.standing_near`). Vazio, o protagonista
## empurra sozinho. Uma função, e não o grupo, para este script não depender do `Party`,
## que depende do `Player`, que depende deste: um ciclo de dependência entre scripts os
## deixa presos na memória até o jogo fechar.
var helpers_near: Callable


func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	if blocks_sight:
		collision_layer |= PhysicsLayers.SIGHT
	collision_mask = PhysicsLayers.WORLD
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	add_child(collision)


func position_m() -> Vector2:
	return global_position / GameConfig.PX_PER_M


## Quantos companheiros de pé estão perto o bastante para ajudar. O(m), m membros.
func helpers() -> int:
	if not helpers_near.is_valid():
		return 0
	var count: int = helpers_near.call(position_m(), help_radius_m + _half_extent())
	return maxi(count, 0)


## A velocidade de empurrar, em m/s: a de quem empurra sozinho mais a ajuda de cada
## companheiro por perto.
func push_speed(alone: float, per_helper: float) -> float:
	return maxf(alone, 0.0) + maxf(per_helper, 0.0) * helpers()


## Move o móvel `motion_px` (em pixels), parando no que estiver no caminho. Devolve quanto
## andou de verdade.
func push(motion_px: Vector2) -> Vector2:
	if motion_px.is_zero_approx():
		return Vector2.ZERO
	var collision := move_and_collide(motion_px)
	var done := motion_px if collision == null else collision.get_travel()
	if not done.is_zero_approx():
		moved.emit()
	return done


## Diz se o ponto (em pixels) está encostado no móvel, com folga de `margin_px`.
func touches(point: Vector2, margin_px: float) -> bool:
	var size_px := size_m * GameConfig.PX_PER_M
	return Rect2(global_position - size_px / 2.0, size_px).grow(margin_px).has_point(point)


func _half_extent() -> float:
	return maxf(size_m.x, size_m.y) / 2.0
