@tool
class_name FallingDebris
extends Node2D
## Um pedaço do teto que cai (cena 4, o desabamento): a sombra cresce no chão por
## `warn_time` segundos, para dar tempo de sair ou de esquivar (MV02), e então o pedaço
## bate. Quem estiver no raio leva o golpe; a esquiva no momento certo passa ilesa, porque
## o protagonista fica invulnerável nela. Com `leaves_rubble`, o entulho fica e fecha a
## passagem.
##
## O roteiro chama `drop`, em geral quando o protagonista entra numa `TriggerZone`.

## Emitido quando o pedaço bate no chão, para a câmera tremer.
signal landed(hit_player: bool)

const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
const WARN_COLOR: Color = Color(0.95, 0.55, 0.3, 0.9)
const RUBBLE_COLOR: Color = Color("80776b")

@export var radius_m: float = 1.2:
	set(value):
		radius_m = maxf(value, 0.2)
		queue_redraw()
@export var warn_time: float = 0.9
@export var damage: float = 18.0
## O entulho fica depois da queda, sólido, do tamanho do raio.
@export var leaves_rubble: bool = false

## Quem pode ser atingido.
var player: Player

var _left: float = -1.0
var _fallen: bool = false


func _ready() -> void:
	set_process(false)


## Começa a queda. Uma segunda chamada não faz nada.
func drop() -> void:
	if _left >= 0.0 or _fallen:
		return
	_left = maxf(warn_time, 0.05)
	set_process(true)
	queue_redraw()


func has_fallen() -> bool:
	return _fallen


func is_falling() -> bool:
	return _left >= 0.0


## Só roda durante o aviso. O(1).
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		_land()


func _land() -> void:
	set_process(false)
	_left = -1.0
	_fallen = true
	var hit_player := false
	if is_instance_valid(player):
		var reach := radius_m * GameConfig.PX_PER_M
		if player.global_position.distance_to(global_position) <= reach:
			var hit := HitInfo.new()
			hit.origin = global_position / GameConfig.PX_PER_M
			hit.damage = damage
			hit_player = player.take_hit(hit)
	if leaves_rubble:
		_leave_rubble()
	queue_redraw()
	landed.emit(hit_player)


func _leave_rubble() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = PhysicsLayers.WORLD | PhysicsLayers.SIGHT
	var shape := RectangleShape2D.new()
	shape.size = Vector2.ONE * radius_m * 1.4 * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _draw() -> void:
	var radius := radius_m * GameConfig.PX_PER_M
	if Engine.is_editor_hint():
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, WARN_COLOR, 1.5)
		return
	if _fallen:
		if leaves_rubble:
			var side := radius_m * 1.4 * GameConfig.PX_PER_M
			draw_rect(Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side), RUBBLE_COLOR)
		return
	if _left < 0.0:
		return
	# A sombra cresce até o tamanho do pedaço; o contorno mostra onde ele vai bater.
	var progress := 1.0 - clampf(_left / maxf(warn_time, 0.05), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * (0.25 + 0.75 * progress), SHADOW_COLOR)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, WARN_COLOR, 2.0)
