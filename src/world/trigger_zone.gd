@tool
class_name TriggerZone
extends Area2D
## Uma área invisível que avisa quando o protagonista entra nela: o roteiro do lugar usa
## para começar um momento da cena (um infectado que aparece, o ônibus que chega).
##
## Avisa uma vez só, a menos que `once` seja falso. `armed` desligado ignora a entrada,
## para o roteiro ligar a área só na hora certa.

signal entered(by: Player)

## Largura e altura, em metros, centradas no nó.
@export var size_m: Vector2 = Vector2(2.0, 2.0):
	set(value):
		size_m = value.max(Vector2(0.1, 0.1))
		queue_redraw()
@export var once: bool = true
@export var armed: bool = true

var _fired: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = PhysicsLayers.PLAYER
	monitorable = false
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	add_child(collision)
	body_entered.connect(_on_body_entered)


## Diz se já avisou (e não avisa de novo).
func has_fired() -> bool:
	return _fired


## No editor, a área aparece como um contorno; no jogo, não aparece.
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var size_px := size_m * GameConfig.PX_PER_M
	draw_rect(Rect2(-size_px * 0.5, size_px), Color(0.3, 0.8, 1.0, 0.6), false, 2.0)


func _on_body_entered(body: Node2D) -> void:
	if not armed or (once and _fired) or not body is Player:
		return
	_fired = true
	entered.emit(body as Player)
