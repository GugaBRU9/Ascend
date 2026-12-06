class_name PlayerVisual
extends Node2D
## Aparência provisória do protagonista e retorno visual do movimento (MV10 e RV01).
##
## Desenha um círculo com um traço na direção do ataque. O círculo estica ao acelerar,
## achata ao frear, solta poeira ao inverter a direção e muda de cor agachado ou
## invulnerável. Só lê o estado do `Player`; nenhuma regra depende deste nó (RV02).

const AIM_MARK_WIDTH: float = 3.0
const STRETCH_LIMIT: float = 0.3
## Quanto a mudança de velocidade de um passo de física vira esticamento.
const STRETCH_GAIN: float = 3.0
## Por quanto tempo o esticamento de um passo fica valendo, em segundos.
const STRETCH_HOLD: float = 0.08
const STRETCH_SHARPNESS: float = 25.0
const DODGE_STRETCH: float = 0.35
const CROUCH_SCALE: float = 0.75
const DUST_AMOUNT: int = 8

var _player: Player
var _dust: CPUParticles2D
var _radius: float = GameConfig.to_px(0.35)
var _previous_speed_ratio: float = 0.0
var _stretch: float = 0.0
var _stretch_target: float = 0.0
var _stretch_hold: float = 0.0
var _move_angle: float = 0.0
var _traversal_scale: float = 1.0
var _traversal_tween: Tween = null


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		GameLog.error("visual", "PlayerVisual precisa ser filho direto de um Player.")
		set_process(false)
		set_physics_process(false)
		return
	_dust = _build_dust()
	add_child(_dust)
	_player.dodge_started.connect(_on_dodge_started)
	_player.turned_sharply.connect(_emit_dust)
	_player.traversal_started.connect(_on_traversal_started)


## Mede a mudança de velocidade no ritmo da física. O(1).
func _physics_process(_delta: float) -> void:
	var run_speed_px := GameConfig.to_px(_player.tuning.run_speed)
	var speed_ratio := _player.velocity.length() / run_speed_px
	var change := speed_ratio - _previous_speed_ratio
	_previous_speed_ratio = speed_ratio
	if _player.velocity.length_squared() > 1.0:
		_move_angle = _player.velocity.angle()
	if absf(change) > 0.01:
		_stretch_target = clampf(change * STRETCH_GAIN, -STRETCH_LIMIT, STRETCH_LIMIT)
		_stretch_hold = STRETCH_HOLD


## Suaviza o esticamento e pede o redesenho. O(1): quatro comandos de desenho por quadro.
func _process(delta: float) -> void:
	_stretch_hold -= delta
	if _stretch_hold <= 0.0:
		_stretch_target = 0.0
	var target := DODGE_STRETCH if _player.state == Player.State.DODGING else _stretch_target
	_stretch = lerpf(_stretch, target, 1.0 - exp(-STRETCH_SHARPNESS * delta))
	queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var body_scale := Vector2(1.0 + _stretch, 1.0 - _stretch) * _traversal_scale
	if _player.is_crouching():
		body_scale *= CROUCH_SCALE
	# O círculo é girado para a direção do movimento antes de esticar nesse eixo.
	draw_set_transform(Vector2.ZERO, _move_angle, body_scale)
	draw_circle(Vector2.ZERO, _radius, _body_color())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var aim := _player.aim_direction
	draw_line(aim * _radius * 1.25, aim * _radius * 2.1, Palette.PLAYER_AIM, AIM_MARK_WIDTH)


func _body_color() -> Color:
	if _player.is_invulnerable():
		return Palette.PLAYER_INVULNERABLE
	if _player.is_crouching():
		return Palette.PLAYER_CROUCHED
	return Palette.PLAYER


func _build_dust() -> CPUParticles2D:
	var dust := CPUParticles2D.new()
	dust.emitting = false
	dust.one_shot = true
	dust.amount = DUST_AMOUNT
	dust.lifetime = 0.35
	dust.explosiveness = 0.9
	dust.direction = Vector2.UP
	dust.spread = 180.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = GameConfig.to_px(0.6)
	dust.initial_velocity_max = GameConfig.to_px(1.6)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = Palette.DUST
	dust.show_behind_parent = true
	return dust


# As partículas são um único nó reutilizado a cada emissão (CD07).
func _emit_dust() -> void:
	_dust.restart()
	_dust.emitting = true


func _on_dodge_started(_direction: Vector2) -> void:
	_emit_dust()


# Pular e escalar aumentam o círculo; passar por baixo diminui.
func _on_traversal_started(kind: MovementTuning.Traversal, duration: float) -> void:
	var peak := 0.6 if kind == MovementTuning.Traversal.CRAWL else 1.3
	if _traversal_tween != null:
		_traversal_tween.kill()
	_traversal_tween = create_tween()
	_traversal_tween.tween_property(self, "_traversal_scale", peak, duration * 0.5)
	_traversal_tween.tween_property(self, "_traversal_scale", 1.0, duration * 0.5)
