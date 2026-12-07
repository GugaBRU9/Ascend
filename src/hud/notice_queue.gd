class_name NoticeQueue
extends RefCounted
## Fila dos avisos do canto da tela (UI01): no máximo 3 ao mesmo tempo, cada um por 3 s.
## Os que chegam com a tela cheia esperam a vez; com alguém esperando, o aviso mais antigo
## da tela sai mais cedo, e tanto mais cedo quanto mais avisos esperam, para um aviso novo
## não aparecer muito depois do que ele conta.

const MAX_SHOWN: int = 3
const SHOW_TIME: float = 3.0
## Tempo que resta ao aviso mais antigo da tela quando há um esperando; com n esperando,
## o tempo é dividido por n.
const HURRY_TIME: float = 0.8
## Avisos esperando além disto são descartados, os mais antigos primeiro.
const MAX_WAITING: int = 12
## Cabe em duas linhas do HUD (`HudNotices.MAX_WIDTH_PX`); as dicas mais longas do jogo têm
## perto de 70 caracteres.
const MAX_TEXT_LENGTH: int = 120

var _shown: PackedStringArray = PackedStringArray()
var _time_left: PackedFloat32Array = PackedFloat32Array()
var _waiting: PackedStringArray = PackedStringArray()


## Põe um aviso na fila. Um aviso igual a um que já está na tela só renova o tempo dele.
## Devolve se o que está na tela mudou. O(n), com n no máximo 3.
func push(text: String) -> bool:
	var line := text.strip_edges().left(MAX_TEXT_LENGTH)
	if line.is_empty():
		return false
	var index := _shown.find(line)
	if index >= 0:
		_time_left[index] = SHOW_TIME
		return false
	if _shown.size() < MAX_SHOWN:
		_shown.append(line)
		_time_left.append(SHOW_TIME)
		return true
	if _waiting.has(line):
		return false
	if _waiting.size() >= MAX_WAITING:
		_waiting.remove_at(0)
	_waiting.append(line)
	return false


## Avança `delta` segundos: tira os avisos vencidos e chama os que esperavam. Devolve se o
## que está na tela mudou. O(n), com n no máximo 3.
func tick(delta: float) -> bool:
	var changed := false
	if not _waiting.is_empty() and not _shown.is_empty():
		_time_left[0] = minf(_time_left[0], HURRY_TIME / _waiting.size())
	for index: int in range(_shown.size() - 1, -1, -1):
		_time_left[index] -= delta
		if _time_left[index] <= 0.0:
			_shown.remove_at(index)
			_time_left.remove_at(index)
			changed = true
	while _shown.size() < MAX_SHOWN and not _waiting.is_empty():
		_shown.append(_waiting[0])
		_time_left.append(SHOW_TIME)
		_waiting.remove_at(0)
		changed = true
	return changed


## Os avisos na tela agora, do mais antigo para o mais novo.
func shown() -> PackedStringArray:
	return _shown


func waiting_count() -> int:
	return _waiting.size()


func clear() -> void:
	_shown.clear()
	_time_left.clear()
	_waiting.clear()
