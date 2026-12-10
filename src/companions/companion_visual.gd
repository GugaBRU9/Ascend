class_name CompanionVisual
extends Node2D
## Aparência provisória de um companheiro (RV01 e RV03).
##
## Cada um tem uma forma (quadrado, triângulo ou hexágono) e a inicial do nome, para ser
## reconhecido sem depender da cor. Ele encolhe quando o grupo está agachado, pisca ao
## levar um golpe, mostra o arco do golpe e fica achatado e escuro quando cai, com um anel
## pulsando para chamar o jogador (CB08). Só lê o estado do `Companion`; nenhuma regra
## depende deste nó (RV02).

const BLINK_TIME: float = 0.12
const SWING_TIME: float = 0.12
const SWING_POINTS: int = 10
const CROUCH_SCALE: float = 0.75
const DOWNED_SCALE: float = 0.6
const FACING_MARK_WIDTH: float = 3.0
const INITIAL_FONT_SIZE: int = 12
const DOWNED_RING_WIDTH: float = 2.0
## Pulsos por segundo do anel de quem está caído.
const DOWNED_PULSE_RATE: float = 1.5

var _companion: Companion
var _blink_left: float = 0.0
var _swing_left: float = 0.0
var _swing_points: PackedVector2Array = PackedVector2Array()
var _pulse: float = 0.0


func _ready() -> void:
	_companion = get_parent() as Companion
	if _companion == null:
		GameLog.error("visual", "CompanionVisual precisa ser filho direto de um Companion.")
		set_process(false)
		return
	_companion.hurt.connect(_on_hurt)
	_companion.attack_struck.connect(_on_attack_struck)


## O(1): no máximo cinco comandos de desenho por quadro.
func _process(delta: float) -> void:
	_blink_left = maxf(_blink_left - delta, 0.0)
	_swing_left = maxf(_swing_left - delta, 0.0)
	_pulse = fmod(_pulse + delta * DOWNED_PULSE_RATE, 1.0)
	queue_redraw()


func _draw() -> void:
	if _companion == null or _companion.brain == null:
		return
	var brain := _companion.brain
	var radius := GameConfig.to_px(_companion.data.body_radius)
	if _swing_left > 0.0:
		var swing_color := Palette.ALLY_SWING
		swing_color.a *= _swing_left / SWING_TIME
		draw_colored_polygon(_swing_points, swing_color)
	if brain.is_downed():
		var ring := Palette.ALLY_MARK
		ring.a = 1.0 - _pulse
		draw_arc(Vector2.ZERO, radius * (1.2 + _pulse), 0.0, TAU, 24, ring, DOWNED_RING_WIDTH)
	var body_scale := Vector2.ONE
	if brain.is_downed():
		body_scale = Vector2(1.0, DOWNED_SCALE)
	elif brain.mode == MovementMode.Mode.CROUCH:
		body_scale = Vector2.ONE * CROUCH_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, body_scale)
	draw_colored_polygon(_outline(radius), _body_color(brain))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not brain.is_downed():
		var facing := brain.facing
		draw_line(
			facing * radius * 1.25, facing * radius * 1.9, Palette.ALLY_MARK, FACING_MARK_WIDTH
		)
	_draw_initial()


# A inicial do nome, no meio do corpo.
func _draw_initial() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var initial := _companion.data.display_name.left(1)
	var width := GameConfig.to_px(_companion.data.body_radius) * 2.0
	draw_string(
		font,
		Vector2(-width * 0.5, INITIAL_FONT_SIZE * 0.35),
		initial,
		HORIZONTAL_ALIGNMENT_CENTER,
		width,
		INITIAL_FONT_SIZE,
		Palette.ALLY_MARK
	)


func _outline(radius: float) -> PackedVector2Array:
	var sides := 4
	var start := PI * 0.25
	var size := radius * 1.25
	match _companion.data.silhouette:
		CompanionData.Silhouette.TRIANGLE:
			sides = 3
			start = -PI * 0.5
			size = radius * 1.45
		CompanionData.Silhouette.HEXAGON:
			sides = 6
			start = 0.0
			size = radius * 1.15
	var points := PackedVector2Array()
	for side: int in sides:
		points.append(Vector2.from_angle(start + TAU * float(side) / float(sides)) * size)
	return points


func _body_color(brain: CompanionBrain) -> Color:
	if _blink_left > 0.0:
		return Palette.HIT_FLASH
	if brain.is_downed():
		return Palette.ALLY_DOWNED
	return Palette.ALLY


func _on_hurt(_damage: float) -> void:
	_blink_left = BLINK_TIME


# Guarda o setor do golpe para desenhá-lo sumindo aos poucos. O(1): 12 pontos por golpe.
func _on_attack_struck(hit: HitInfo, _hits: int) -> void:
	var reach := GameConfig.to_px(hit.reach)
	var middle := hit.direction.angle()
	_swing_points = PackedVector2Array([Vector2.ZERO])
	for point: int in SWING_POINTS + 1:
		var offset := lerpf(-0.5, 0.5, float(point) / float(SWING_POINTS)) * hit.arc
		_swing_points.append(Vector2.from_angle(middle + offset) * reach)
	_swing_left = SWING_TIME
