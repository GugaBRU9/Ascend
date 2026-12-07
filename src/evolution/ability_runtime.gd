class_name AbilityRuntime
extends RefCounted
## O tempo das habilidades em jogo (CB07): a recarga de cada um dos 2 espaços e o efeito
## da Disparada, que dura alguns segundos.
##
## Regra pura. O `Player` avança o tempo e pergunta se um espaço está pronto.

var _left: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _total: PackedFloat32Array = PackedFloat32Array([1.0, 1.0])
var _dash_left: float = 0.0
var _dash_bonus: float = 0.0


## Avança `delta` segundos. O(1).
func tick(delta: float) -> void:
	for slot: int in _left.size():
		_left[slot] = maxf(_left[slot] - delta, 0.0)
	_dash_left = maxf(_dash_left - delta, 0.0)


func is_ready(slot: int) -> bool:
	return _valid(slot) and _left[slot] <= 0.0


## Quanto falta da recarga do espaço `slot`, de 1 (acabou de usar) a 0 (pronto).
func cooldown_ratio(slot: int) -> float:
	if not _valid(slot):
		return 0.0
	return clampf(_left[slot] / _total[slot], 0.0, 1.0)


func cooldown_left(slot: int) -> float:
	return _left[slot] if _valid(slot) else 0.0


## Começa a recarga do espaço `slot`, de `seconds` segundos.
func start_cooldown(slot: int, seconds: float) -> void:
	if not _valid(slot):
		return
	_total[slot] = maxf(seconds, 0.01)
	_left[slot] = _total[slot]


## A Disparada: `bonus` a mais no passo por `seconds`. Uma nova troca a anterior.
func start_dash(bonus: float, seconds: float) -> void:
	_dash_bonus = maxf(bonus, 0.0)
	_dash_left = maxf(seconds, 0.0)


func is_dashing() -> bool:
	return _dash_left > 0.0


func move_scale() -> float:
	return 1.0 + _dash_bonus if _dash_left > 0.0 else 1.0


## Zera as recargas e os efeitos, ao recomeçar.
func clear() -> void:
	_left.fill(0.0)
	_dash_left = 0.0


func _valid(slot: int) -> bool:
	return slot >= 0 and slot < _left.size()
