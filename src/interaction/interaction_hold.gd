class_name InteractionHold
extends RefCounted
## Conta o tempo de uma interação que pede para segurar o botão, como levantar um
## companheiro caído (CB08). Regra pura, em segundos.

enum Result { NONE, HOLDING, DONE, CANCELLED }

## Folga para erro de arredondamento ao somar passos de física.
const EPSILON: float = 0.000001

var _needed: float = 0.0
var _elapsed: float = 0.0
var _active: bool = false


## Começa a contar uma interação que precisa de `hold_time` segundos.
func begin(hold_time: float) -> void:
	_needed = maxf(hold_time, 0.0)
	_elapsed = 0.0
	_active = true


func is_active() -> bool:
	return _active


## Quanto do tempo já passou, de 0 a 1. Zero quando não há interação em curso.
func progress() -> float:
	if not _active or _needed <= 0.0:
		return 0.0
	return clampf(_elapsed / _needed, 0.0, 1.0)


func cancel() -> void:
	_active = false
	_elapsed = 0.0


## Avança `delta` segundos. `still_valid` diz se o botão continua apertado e o alvo
## continua ao alcance; se não, a interação é cancelada. Devolve DONE no passo em que o
## tempo se completa. O(1).
func tick(delta: float, still_valid: bool) -> Result:
	if not _active:
		return Result.NONE
	if not still_valid:
		cancel()
		return Result.CANCELLED
	_elapsed += delta
	if _elapsed + EPSILON >= _needed:
		cancel()
		return Result.DONE
	return Result.HOLDING
