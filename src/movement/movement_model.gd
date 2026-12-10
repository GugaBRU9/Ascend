class_name MovementModel
extends RefCounted
## Calcula a velocidade do personagem a cada passo de física (MV01).
##
## Regra sem nó e sem engine de física: recebe a velocidade atual e a direção pedida e
## devolve a nova velocidade. Guarda só se há uma virada em curso. Unidades: metros e
## segundos.

## Abaixo deste alinhamento entre a velocidade e a direção pedida, conta como virada.
## 0.5 equivale a 60 graus.
const TURN_ALIGNMENT: float = 0.5
## Fração da velocidade de corrida acima da qual uma inversão levanta poeira (MV10).
const SHARP_TURN_SPEED_RATIO: float = 0.8

var _tuning: MovementTuning
# Verdadeiro enquanto uma virada está em curso, para ela manter a taxa rápida até o fim.
var _turning: bool = false


func _init(tuning: MovementTuning) -> void:
	_tuning = tuning


## Devolve a velocidade depois de `delta` segundos.
## `wish_direction` é a direção pedida, normalizada, ou zero para parar.
## O(1): uma comparação e uma interpolação de vetor.
func step(velocity: Vector2, wish_direction: Vector2, target_speed: float, delta: float) -> Vector2:
	var target := wish_direction * target_speed
	var next := velocity.move_toward(target, _rate(velocity, wish_direction) * delta)
	if next.is_equal_approx(target):
		_turning = false
	return next


## Diz se o personagem, em plena corrida, pediu a direção oposta à do movimento.
func is_sharp_turn(velocity: Vector2, wish_direction: Vector2) -> bool:
	if wish_direction == Vector2.ZERO:
		return false
	if velocity.length() < _tuning.run_speed * SHARP_TURN_SPEED_RATIO:
		return false
	return velocity.normalized().dot(wish_direction) < 0.0


# Taxa de mudança da velocidade, em m/s². As três taxas são calculadas sobre a velocidade
# de corrida, então os modos mais lentos respondem no mesmo tempo ou mais rápido.
func _rate(velocity: Vector2, wish_direction: Vector2) -> float:
	if wish_direction == Vector2.ZERO:
		_turning = false
		return _tuning.run_speed / _tuning.stop_time
	var moving := velocity.length_squared() > 0.0001
	if moving and velocity.normalized().dot(wish_direction) < TURN_ALIGNMENT:
		_turning = true
	if _turning:
		# Inverter exige percorrer duas vezes a velocidade de corrida no tempo de virada.
		return 2.0 * _tuning.run_speed / _tuning.reverse_time
	return _tuning.run_speed / _tuning.accel_time
