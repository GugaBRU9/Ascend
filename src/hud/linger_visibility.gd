class_name LingerVisibility
extends RefCounted
## Regra de quando um elemento do HUD aparece (UI01): enquanto a condição dele vale e por
## mais um tempo depois que ela deixa de valer.

## Tempo, em segundos, que o elemento continua na tela depois que a condição acaba.
var linger: float

var _active: bool = false
var _left: float = 0.0


func _init(linger_time: float = 3.0) -> void:
	linger = maxf(linger_time, 0.0)


## Avança `delta` segundos com a condição valendo ou não. Devolve se o elemento aparece.
## O(1).
func tick(delta: float, condition: bool) -> bool:
	_active = condition
	if condition:
		_left = maxf(_left, linger)
	else:
		_left = maxf(_left - delta, 0.0)
	return is_showing()


## Mostra o elemento por `seconds` segundos, sem depender da condição.
func show_for(seconds: float) -> void:
	_left = maxf(_left, seconds)


func hide() -> void:
	_active = false
	_left = 0.0


func is_showing() -> bool:
	return _active or _left > 0.0
