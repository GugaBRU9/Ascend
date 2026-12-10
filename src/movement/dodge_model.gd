class_name DodgeModel
extends RefCounted
## Regras da esquiva (MV03): deslocamento, invulnerabilidade, cargas e recarga.
##
## Regra pura, sem nó. Unidades: metros e segundos.

## Distância restante abaixo da qual a esquiva é dada como concluída.
const DISTANCE_EPSILON: float = 0.0001

## Cargas disponíveis agora.
var charges: int
## Direção da esquiva em curso, ou da última.
var direction: Vector2 = Vector2.ZERO
## Multiplica o tempo de recarga. Ferimentos mexem aqui: costas distendidas usam 1.5 (SB05).
var recharge_time_scale: float = 1.0

var _tuning: MovementTuning
var _active: bool = false
var _elapsed: float = 0.0
var _remaining: float = 0.0
var _recharge_progress: float = 0.0


func _init(tuning: MovementTuning) -> void:
	_tuning = tuning
	charges = tuning.dodge_charges


func is_active() -> bool:
	return _active


## Verdadeiro no trecho inicial da esquiva, em que o personagem não recebe dano.
func is_invulnerable() -> bool:
	return _active and _elapsed < _tuning.dodge_invulnerability


## Começa uma esquiva na direção dada, gastando uma carga.
## Devolve falso se já há uma esquiva em curso, se não há carga ou se a direção é nula.
func try_start(wish_direction: Vector2) -> bool:
	if _active or charges <= 0 or wish_direction.is_zero_approx():
		return false
	charges -= 1
	direction = wish_direction.normalized()
	_active = true
	_elapsed = 0.0
	_remaining = _tuning.dodge_distance
	return true


## Avança a esquiva em `delta` segundos e devolve o deslocamento deste passo, em metros.
## O último passo é encurtado para a distância total ser exata. O(1).
func advance(delta: float) -> Vector2:
	if not _active:
		return Vector2.ZERO
	var speed := _tuning.dodge_distance / _tuning.dodge_duration
	var step_length := minf(speed * delta, _remaining)
	_remaining -= step_length
	_elapsed += delta
	if _remaining <= DISTANCE_EPSILON:
		_active = false
		_remaining = 0.0
	return direction * step_length


## Devolve uma carga de esquiva na hora (o pulso de Mente). Falso se já estavam todas.
func add_charge() -> bool:
	if charges >= _tuning.dodge_charges:
		return false
	charges += 1
	if charges >= _tuning.dodge_charges:
		_recharge_progress = 0.0
	return true


## Avança a recarga das cargas, uma de cada vez. O(1) amortizado.
func recharge(delta: float) -> void:
	if charges >= _tuning.dodge_charges:
		_recharge_progress = 0.0
		return
	var time_per_charge := _tuning.dodge_recharge_time * maxf(recharge_time_scale, 0.01)
	_recharge_progress += delta
	while _recharge_progress >= time_per_charge and charges < _tuning.dodge_charges:
		_recharge_progress -= time_per_charge
		charges += 1
	if charges >= _tuning.dodge_charges:
		_recharge_progress = 0.0
