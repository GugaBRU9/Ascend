class_name Interactable
extends Area2D
## Algo com que o protagonista interage apertando Interagir: um alarme, uma pessoa, um
## objeto, um companheiro caído.
##
## É uma área redonda na camada de interações, com o raio do alcance. O `Player` acha a
## mais próxima que contém o centro dele, mostra o aviso (RF14.1) e chama `interact`; quem
## usa este nó escuta `interacted`.

signal interacted(by: Player)

## Texto curto do que a interação faz, para o aviso na tela (RF14.1 e UI08).
@export var prompt: String = ""
## Distância do centro, em metros, até onde a interação fica ao alcance (RF14.1).
@export var reach_m: float = 1.5:
	set(value):
		reach_m = maxf(value, 0.1)
		_circle.radius = GameConfig.to_px(reach_m)
## Tempo, em segundos, que o botão precisa ficar apertado. Zero: um toque basta.
@export var hold_time: float = 0.0
## Desligada, a interação não é achada nem mostra aviso.
@export var enabled: bool = true:
	set(value):
		enabled = value
		collision_layer = PhysicsLayers.INTERACTIONS if enabled else 0

var _circle: CircleShape2D = CircleShape2D.new()


func _init() -> void:
	collision_layer = PhysicsLayers.INTERACTIONS
	collision_mask = 0
	monitoring = false
	_circle.radius = GameConfig.to_px(reach_m)
	var collision := CollisionShape2D.new()
	collision.shape = _circle
	add_child(collision)


## Diz se um ponto do mundo, em pixels, está ao alcance desta interação. O(1).
func contains(point_px: Vector2) -> bool:
	return enabled and global_position.distance_to(point_px) <= _circle.radius


func interact(by: Player) -> void:
	if enabled:
		interacted.emit(by)
