class_name PlayerVisual
extends Node2D
## Aparência provisória do protagonista e retorno visual do movimento (MV10 e RV01).
##
## Desenha um círculo com um traço na direção do ataque. O círculo estica ao acelerar,
## achata ao frear, solta poeira ao inverter a direção e muda de cor agachado ou
## invulnerável. No combate, mostra o arco de cada golpe, o anel do golpe carregado e um
## clarão ao levar dano (CB06). Só lê o estado do `Player`; nenhuma regra depende deste nó
## (RV02).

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
const SWING_TIME: float = 0.12
const SWING_POINTS: int = 12
const HURT_FLASH_TIME: float = 0.15
const CHARGE_RING_WIDTH: float = 3.0
## O anel dos passos (SB02): fixo em volta do personagem, com o raio até onde os passos
## são ouvidos. Discreto, e só com infectados na área, onde o barulho importa.
const STEP_RING_ALPHA: float = 0.28
const STEP_RING_WIDTH: float = 1.5
const STEP_RING_POINTS: int = 64
## Quão rápido o anel aparece, some e muda de raio (andar e correr), por segundo.
const STEP_RING_SHARPNESS: float = 8.0
## Até onde um infectado precisa estar, em metros, para o anel dos passos aparecer: um
## pouco além do raio da corrida (8 m). Longe disso, os passos não importam.
const STEP_RING_NEAR_M: float = 14.0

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
var _swing_left: float = 0.0
var _swing_points: PackedVector2Array = PackedVector2Array()
var _swing_color: Color = Palette.PLAYER_SWING
var _hurt_left: float = 0.0
var _step_ring_m: float = 0.0
var _step_ring_alpha: float = 0.0
# Os infectados perto, para o anel dos passos; reaproveitada a cada quadro.
var _near: Array[Infected] = []


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		GameLog.error("visual", "PlayerVisual precisa ser filho direto de um Player.")
		set_process(false)
		set_physics_process(false)
		return
	_dust = _build_dust()
	add_child(_dust)
	var flash := AbilityFlash.new()
	add_child(flash)
	flash.listen_to(_player)
	_player.dodge_started.connect(_on_dodge_started)
	_player.turned_sharply.connect(_emit_dust)
	_player.traversal_started.connect(_on_traversal_started)
	_player.attack_struck.connect(_on_attack_struck)
	_player.hurt.connect(_on_hurt)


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


## Suaviza o esticamento e pede o redesenho. O(1): no máximo seis comandos de desenho por
## quadro.
func _process(delta: float) -> void:
	_swing_left = maxf(_swing_left - delta, 0.0)
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_stretch_hold -= delta
	if _stretch_hold <= 0.0:
		_stretch_target = 0.0
	var target := DODGE_STRETCH if _player.state == Player.State.DODGING else _stretch_target
	_stretch = lerpf(_stretch, target, 1.0 - exp(-STRETCH_SHARPNESS * delta))
	_update_step_ring(delta)
	queue_redraw()


## Raio do anel dos passos agora, em metros (zero: sem anel).
func step_ring_radius_m() -> float:
	return _step_ring_m if _step_ring_alpha > 0.01 else 0.0


## Quanto o anel dos passos está visível, de 0 a 1.
func step_ring_alpha() -> float:
	return _step_ring_alpha


# O anel aparece e some aos poucos, e acompanha a troca entre andar e correr, em vez de
# pulsar a cada passo. O(1).
func _update_step_ring(delta: float) -> void:
	var field := _player.enemy_field
	var heard := false
	if field != null and field.alive_count() > 0:
		_near.clear()
		field.infected_near(_player.position_m(), STEP_RING_NEAR_M, _near)
		heard = not _near.is_empty()
	var speed_m := _player.velocity.length() / GameConfig.PX_PER_M
	var moving := heard and not _player.is_dead()
	var radius := _player.noise.step_radius(speed_m, _player.mode) if moving else 0.0
	var blend := 1.0 - exp(-STEP_RING_SHARPNESS * delta)
	_step_ring_alpha = lerpf(_step_ring_alpha, 1.0 if radius > 0.0 else 0.0, blend)
	if radius > 0.0:
		_step_ring_m = radius if _step_ring_m <= 0.0 else lerpf(_step_ring_m, radius, blend)
	elif _step_ring_alpha <= 0.01:
		_step_ring_m = 0.0


func _draw() -> void:
	if _player == null:
		return
	_draw_step_ring()
	if _swing_left > 0.0:
		var swing_color := _swing_color
		swing_color.a *= _swing_left / SWING_TIME
		draw_colored_polygon(_swing_points, swing_color)
	var body_scale := Vector2(1.0 + _stretch, 1.0 - _stretch) * _traversal_scale
	if _player.is_crouching():
		body_scale *= CROUCH_SCALE
	# O círculo é girado para a direção do movimento antes de esticar nesse eixo.
	draw_set_transform(Vector2.ZERO, _move_angle, body_scale)
	draw_circle(Vector2.ZERO, _radius, _body_color())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var aim := _player.aim_direction
	draw_line(aim * _radius * 1.25, aim * _radius * 2.1, Palette.PLAYER_AIM, AIM_MARK_WIDTH)
	_draw_charge_ring()


func _draw_step_ring() -> void:
	if _step_ring_alpha <= 0.01 or _step_ring_m <= 0.0:
		return
	var color := Palette.NOISE
	color.a *= STEP_RING_ALPHA * _step_ring_alpha
	var radius := GameConfig.to_px(_step_ring_m)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, STEP_RING_POINTS, color, STEP_RING_WIDTH)


# O anel do golpe carregado fecha em volta do personagem conforme a carga enche e muda de
# cor quando o golpe está pronto para ser solto.
func _draw_charge_ring() -> void:
	var ratio := _player.charge_ratio()
	if ratio <= 0.0:
		return
	var color := Palette.PLAYER_CHARGE_READY if ratio >= 1.0 else Palette.PLAYER_CHARGE
	var start := -PI * 0.5
	draw_arc(Vector2.ZERO, _radius * 1.6, start, start + TAU * ratio, 32, color, CHARGE_RING_WIDTH)


func _body_color() -> Color:
	if _player.is_dead():
		return Palette.PLAYER_DEAD
	if _hurt_left > 0.0:
		return Palette.HIT_FLASH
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


# Guarda o setor do golpe para desenhá-lo sumindo aos poucos. O(1): 14 pontos por golpe.
func _on_attack_struck(hit: HitInfo, hits: int, _charged: bool) -> void:
	var reach := GameConfig.to_px(hit.reach)
	var middle := hit.direction.angle()
	_swing_points = PackedVector2Array([Vector2.ZERO])
	for index: int in SWING_POINTS + 1:
		var offset := lerpf(-0.5, 0.5, float(index) / float(SWING_POINTS)) * hit.arc
		_swing_points.append(Vector2.from_angle(middle + offset) * reach)
	_swing_color = Palette.PLAYER_SWING_HIT if hits > 0 else Palette.PLAYER_SWING
	_swing_left = SWING_TIME


func _on_hurt(_damage: float) -> void:
	_hurt_left = HURT_FLASH_TIME


# Pular e escalar aumentam o círculo; passar por baixo diminui.
func _on_traversal_started(kind: MovementTuning.Traversal, duration: float) -> void:
	var peak := 0.6 if kind == MovementTuning.Traversal.CRAWL else 1.3
	if _traversal_tween != null:
		_traversal_tween.kill()
	_traversal_tween = create_tween()
	_traversal_tween.tween_property(self, "_traversal_scale", peak, duration * 0.5)
	_traversal_tween.tween_property(self, "_traversal_scale", 1.0, duration * 0.5)
