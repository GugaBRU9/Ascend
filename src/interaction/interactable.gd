class_name Interactable
extends Area2D
## Algo com que o protagonista interage apertando Interagir: um alarme, uma porta, um item.
##
## É uma área redonda na camada de interações. O `Player` procura a mais próxima ao apertar
## o botão e chama `interact`; quem usa este nó escuta `interacted`.

signal interacted(by: Player)

## Texto curto do que a interação faz, para o aviso na tela (UI08).
@export var prompt: String = ""
## Distância, em metros, a partir da qual a interação fica ao alcance.
@export var reach_m: float = 1.2


func _ready() -> void:
	collision_layer = PhysicsLayers.INTERACTIONS
	collision_mask = 0
	monitoring = false
	var circle := CircleShape2D.new()
	circle.radius = GameConfig.to_px(reach_m)
	var collision := CollisionShape2D.new()
	collision.shape = circle
	add_child(collision)


func interact(by: Player) -> void:
	interacted.emit(by)
