class_name Interactable
extends Area2D
## Algo com que o protagonista interage apertando Interagir: um alarme, uma pessoa, um
## objeto, um companheiro caído.
##
## É uma área redonda na camada de interações, com o raio do alcance. Entre as que contêm
## o centro dele, o `Player` escolhe a de maior prioridade e, no empate, a mais próxima;
## mostra o aviso (RF14.1) e chama `interact`. Quem usa este nó escuta `interacted`.
##
## Quem interage chega como `Node2D` (na prática, sempre o `Player`), para este script não
## depender do `Player`, que depende dele: um ciclo de dependência entre scripts os deixa
## presos na memória até o jogo fechar.

## `by` é quem interagiu: o protagonista.
signal interacted(by: Node2D)

## Texto curto do que a interação faz, para o aviso na tela (RF14.1 e UI08).
@export var prompt: String = ""
## Distância do centro, em metros, até onde a interação fica ao alcance (RF14.1).
@export var reach_m: float = 1.5:
	set(value):
		reach_m = maxf(value, 0.1)
		_circle.radius = GameConfig.to_px(reach_m)
## Tempo, em segundos, que o botão precisa ficar apertado. Zero: um toque basta.
@export var hold_time: float = 0.0
## Com mais de uma interação ao alcance, vale a de maior prioridade. Objetos do cenário
## ficam em 0; conversar com um companheiro fica abaixo, para ele não tomar o lugar de um
## objeto ao lado; levantar quem caiu fica acima de tudo.
@export var interact_priority: int = 0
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


func interact(by: Node2D) -> void:
	if enabled:
		interacted.emit(by)
