class_name TapOrHold
extends RefCounted
## Separa o toque rápido do segurar num mesmo botão (UI09): o botão de Personagem abre o
## menu com um toque e mostra o objetivo quando é segurado.
##
## O toque só vale ao soltar, e segurar avisa uma vez, ao passar de `hold_time`.

enum Event { NONE, TAP, HOLD }

## Tempo, em segundos, a partir do qual o aperto conta como segurar.
var hold_time: float = 0.3

var _pressed: bool = false
var _elapsed: float = 0.0
var _held: bool = false
var _cancelled: bool = false


## Avança `delta` segundos com o botão apertado ou solto e devolve o que aconteceu. O(1).
func update(pressed: bool, delta: float) -> Event:
	if pressed:
		return _advance_press(delta)
	var tapped := _pressed and not _held and not _cancelled
	_pressed = false
	return Event.TAP if tapped else Event.NONE


## Diz se o botão está sendo segurado além do tempo do toque.
func is_holding() -> bool:
	return _pressed and _held


## Faz o aperto em curso não valer nada, nem ao soltar. `pressed` diz se o botão está
## apertado agora. Usado quando o aperto já serviu para outra coisa, como fechar um menu.
func cancel(pressed: bool) -> void:
	_pressed = pressed
	_cancelled = pressed
	_held = false


# Um passo com o botão apertado: começa a contar no primeiro e avisa uma vez ao passar do
# tempo de segurar.
func _advance_press(delta: float) -> Event:
	if not _pressed:
		_pressed = true
		_elapsed = 0.0
		_held = false
		_cancelled = false
		return Event.NONE
	if _held or _cancelled:
		return Event.NONE
	_elapsed += delta
	if _elapsed < hold_time:
		return Event.NONE
	_held = true
	return Event.HOLD
