class_name AbilityFlash
extends Node2D
## O retorno visual de uma habilidade (RF12.4 e CB06): um clarão na cor do tipo, em volta
## do protagonista ou em leque na direção da mira, que some em `FLASH_TIME`. A Disparada
## deixa um anel enquanto dura.
##
## Só lê o `Player`; nenhuma regra depende deste nó (RV02).

const FLASH_TIME: float = 0.3
const FILL_ALPHA: float = 0.3
const LINE_WIDTH: float = 3.0
const ARC_POINTS: int = 24
const DASH_RING_M: float = 0.55

var _player: Player
var _left: float = 0.0
var _color: Color = Color.WHITE
var _radius_px: float = 0.0
var _arc: float = TAU
var _direction: Vector2 = Vector2.RIGHT


func _init() -> void:
	set_process(false)


## Passa a mostrar as habilidades de `player`.
func listen_to(player: Player) -> void:
	_player = player
	player.ability_used.connect(_on_ability_used)
	set_process(true)


func is_flashing() -> bool:
	return _left > 0.0


## O(1); só pede desenho enquanto há clarão ou Disparada.
func _process(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		queue_redraw()
	elif _player != null and _player.abilities.is_dashing():
		queue_redraw()
	elif _radius_px > 0.0:
		_radius_px = 0.0
		queue_redraw()


func _draw() -> void:
	if _player != null and _player.abilities.is_dashing():
		var dash_color := EvolutionType.color(EvolutionType.Kind.SPEED)
		draw_arc(Vector2.ZERO, GameConfig.to_px(DASH_RING_M), 0.0, TAU, ARC_POINTS, dash_color, 2.0)
	if _left <= 0.0:
		return
	var fade := _left / FLASH_TIME
	var fill := Color(_color, FILL_ALPHA * fade)
	var line := Color(_color, fade)
	if _arc >= TAU:
		draw_circle(Vector2.ZERO, _radius_px, fill)
		draw_arc(Vector2.ZERO, _radius_px, 0.0, TAU, ARC_POINTS * 2, line, LINE_WIDTH)
		return
	var start := _direction.angle() - _arc * 0.5
	var points := PackedVector2Array([Vector2.ZERO])
	for index: int in ARC_POINTS + 1:
		var angle := start + _arc * index / ARC_POINTS
		points.append(Vector2.from_angle(angle) * _radius_px)
	draw_colored_polygon(points, fill)
	points.append(Vector2.ZERO)
	draw_polyline(points, line, LINE_WIDTH)


func _on_ability_used(ability: AbilityData, direction: Vector2, _hits: int) -> void:
	if ability.effect == AbilityData.Effect.DASH:
		queue_redraw()
		return
	_color = EvolutionType.color(ability.type())
	_radius_px = GameConfig.to_px(ability.radius_m)
	_arc = deg_to_rad(ability.arc_degrees) if ability.arc_degrees < 360.0 else TAU
	_direction = direction
	_left = FLASH_TIME
	queue_redraw()
