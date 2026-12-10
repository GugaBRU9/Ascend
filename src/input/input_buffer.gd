class_name InputBuffer
extends RefCounted
## Guarda comandos apertados um pouco antes da hora (MV05).
##
## Um comando fica guardado por `window` segundos. Quem usa pergunta com `has` e, quando
## consegue executar a ação, chama `clear`. O relógio vem de fora, para o comportamento ser
## igual no jogo e nos testes.

## Folga para erro de arredondamento ao somar passos de física.
const EPSILON: float = 0.000001

var window: float

var _pressed_at: Dictionary = {}


func _init(buffer_window: float) -> void:
	window = maxf(buffer_window, 0.0)


## Registra que `action` foi apertada no instante `now`. O(1).
func press(action: StringName, now: float) -> void:
	_pressed_at[action] = now


## Diz se `action` foi apertada há no máximo `window` segundos. O(1).
func has(action: StringName, now: float) -> bool:
	if not _pressed_at.has(action):
		return false
	var pressed_at: float = _pressed_at[action]
	return now - pressed_at <= window + EPSILON


## Esquece o comando guardado, depois que a ação foi executada. O(1).
func clear(action: StringName) -> void:
	_pressed_at.erase(action)
