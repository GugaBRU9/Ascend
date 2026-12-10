class_name AttackModel
extends RefCounted
## Regras do ataque corpo a corpo (CB01, MV06 e MV07): combo, golpe carregado e investida.
##
## Regra pura, sem nó. Um toque no botão dá um golpe do combo. Continuar segurando depois
## do golpe prepara o golpe carregado, que sai ao soltar o botão. Unidades: metros e
## segundos.

enum State { IDLE, WINDUP, RECOVERY, CHARGING }
enum Strike { NONE, LIGHT, CHARGED }

## Folga para erro de arredondamento ao somar passos de física.
const EPSILON: float = 0.000001

var state: State = State.IDLE
## Multiplica o dano. O ferimento de corte usa 0.8 (SB05).
var damage_scale: float = 1.0
## Multiplica o tempo de carga. O ferimento de queimadura deixa o golpe mais lento (SB05).
var charge_time_scale: float = 1.0
## Multiplica o tempo parado depois de cada golpe. A Velocidade do engaste o diminui.
var recovery_time_scale: float = 1.0
## Dados do último golpe que acertou o tempo de bater. Valem quando `tick` devolve um golpe.
var strike_damage: float = 0.0
var strike_knockback: float = 0.0
var strike_direction: Vector2 = Vector2.ZERO
## Índice do golpe em curso dentro do combo (0 é o primeiro).
var hit_index: int = 0

var _weapon: WeaponData
var _combo_next: int = 0
var _charged: bool = false
var _elapsed: float = 0.0
var _phase_time: float = 0.0
var _idle_time: float = 0.0
var _hold_time: float = 0.0
var _held_since_press: bool = false
var _lunge_left: float = 0.0
var _lunge_speed: float = 0.0


func _init(weapon: WeaponData) -> void:
	_weapon = weapon


func weapon() -> WeaponData:
	return _weapon


## Verdadeiro enquanto o personagem está preso no golpe (preparando ou se recuperando).
func is_committed() -> bool:
	return state == State.WINDUP or state == State.RECOVERY


func is_charging() -> bool:
	return state == State.CHARGING


## Verdadeiro enquanto o golpe em curso é o carregado.
func is_charged_strike() -> bool:
	return _charged and is_committed()


## Quanto da carga está pronta, de 0 a 1.
func charge_ratio() -> float:
	if state != State.CHARGING:
		return 0.0
	return clampf(_hold_time / _charge_time(), 0.0, 1.0)


## Começa um golpe do combo na direção dada. Devolve falso se ainda não pode.
func try_start(direction: Vector2) -> bool:
	if direction.is_zero_approx():
		return false
	if state == State.WINDUP or state == State.CHARGING:
		return false
	if state == State.RECOVERY:
		var combo_over := _charged or _combo_next >= _weapon.combo_length()
		if combo_over or _elapsed + EPSILON < _weapon.combo_window_start:
			return false
	if _combo_next >= _weapon.combo_length():
		_combo_next = 0
	hit_index = _combo_next
	_combo_next += 1
	_charged = false
	_held_since_press = true
	_hold_time = 0.0
	_begin_windup(direction, _weapon.lunge_distance)
	return true


## Avança o ataque em `delta` segundos. `held` diz se o botão continua apertado e `aim` é a
## direção da mira, usada quando o golpe carregado sai. Devolve o golpe que bateu neste
## passo, se houver. O(1).
func tick(delta: float, held: bool, aim: Vector2) -> Strike:
	if not held:
		_held_since_press = false
	if _held_since_press:
		_hold_time += delta
	match state:
		State.WINDUP:
			return _tick_windup(delta)
		State.RECOVERY:
			_tick_recovery(delta)
		State.CHARGING:
			_tick_charging(aim)
		_:
			_tick_idle(delta)
	return Strike.NONE


## Deslocamento da investida neste passo, em metros (MV07). O último passo é encurtado
## para a distância total ser exata. O(1).
func advance_lunge(delta: float) -> Vector2:
	if state != State.WINDUP or _lunge_left <= 0.0:
		return Vector2.ZERO
	var step_length := minf(_lunge_speed * delta, _lunge_left)
	_lunge_left -= step_length
	return strike_direction * step_length


## A esquiva cancela o fim de qualquer ataque e a carga (MV06), mas não o golpe em curso.
func can_cancel() -> bool:
	return state == State.RECOVERY or state == State.CHARGING


## Interrompe o ataque, se `can_cancel` permitir. O combo recomeça do primeiro golpe.
func cancel() -> bool:
	if not can_cancel():
		return false
	_to_idle()
	_combo_next = 0
	return true


## Interrompe o ataque em qualquer ponto, quando o personagem é derrubado ou morre.
func interrupt() -> void:
	_to_idle()
	_combo_next = 0


func _begin_windup(direction: Vector2, lunge_distance: float) -> void:
	state = State.WINDUP
	_elapsed = 0.0
	_idle_time = 0.0
	_phase_time = _weapon.windup_time
	strike_direction = direction.normalized()
	_lunge_left = lunge_distance
	_lunge_speed = lunge_distance / _weapon.windup_time


func _tick_windup(delta: float) -> Strike:
	_elapsed += delta
	if _elapsed + EPSILON < _phase_time:
		return Strike.NONE
	state = State.RECOVERY
	_elapsed = 0.0
	if _charged:
		strike_damage = _weapon.charged_damage * damage_scale
		strike_knockback = _weapon.charged_knockback
		_phase_time = _weapon.charged_recovery_time * _recovery_scale()
		return Strike.CHARGED
	strike_damage = _weapon.combo_damage[hit_index] * damage_scale
	strike_knockback = 0.0
	var is_last := hit_index == _weapon.combo_length() - 1
	_phase_time = _weapon.final_recovery_time if is_last else _weapon.recovery_time
	_phase_time *= _recovery_scale()
	return Strike.LIGHT


func _tick_recovery(delta: float) -> void:
	_elapsed += delta
	if _elapsed + EPSILON < _phase_time:
		return
	if _held_since_press and not _charged:
		state = State.CHARGING
		return
	if _charged:
		_combo_next = 0
	_to_idle()


func _tick_charging(aim: Vector2) -> void:
	if _held_since_press:
		return
	# O botão foi solto: o golpe sai se a carga está pronta; senão, nada acontece.
	if _hold_time + EPSILON >= _charge_time() and not aim.is_zero_approx():
		_charged = true
		_begin_windup(aim, _weapon.charged_lunge_distance)
		return
	_to_idle()


func _tick_idle(delta: float) -> void:
	if _combo_next == 0:
		return
	_idle_time += delta
	if _idle_time >= _weapon.combo_reset_time:
		_combo_next = 0


func _to_idle() -> void:
	state = State.IDLE
	_elapsed = 0.0
	_idle_time = 0.0
	_lunge_left = 0.0
	_held_since_press = false


func _recovery_scale() -> float:
	return clampf(recovery_time_scale, 0.25, 4.0)


func _charge_time() -> float:
	return _weapon.charge_time * maxf(charge_time_scale, 0.01)
