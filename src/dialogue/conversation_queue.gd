class_name ConversationQueue
extends Node
## A fila das conversas de um lugar: cada pedido abre a caixa de diálogo (o jogo para) na
## sua vez, e o roteiro que pediu espera o sinal que `enqueue` devolve.
##
## Um pedido que chega com outra conversa aberta espera a vez dela, em vez de se perder.
## Também espera enquanto um menu segura a pausa: a caixa não abre por cima de um menu. Um
## pedido sem fala nenhuma (ou um diálogo que não abre) termina sozinho no quadro seguinte,
## na ordem da fila, para o roteiro que esperava nunca ficar preso.

## Emitido quando uma conversa termina (mostrada ou não), antes do sinal do pedido.
signal finished(dialogue_id: StringName)
## Emitido quando a última conversa da fila termina e a caixa fica livre.
signal idle


## Um pedido de conversa: o diálogo e o sinal de quando ele termina. Classe de dados.
class Request:
	extends RefCounted

	signal ended(dialogue_id: StringName)

	var dialogue: DialogueScript
	var dialogue_id: StringName = &""


## A caixa onde as conversas aparecem. Sem ela, todo pedido termina sem abrir nada.
var box: DialogueBox

var _pending: Array[Request] = []
var _current: Request
# Pedidos que não abriram e terminam no quadro seguinte.
var _failing: int = 0


func _init() -> void:
	# A fila anda com o jogo pausado: é na pausa de um menu que ela espera a vez.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _ready() -> void:
	if box == null:
		GameLog.error("dialogo", "Fila de conversas sem caixa: as conversas não aparecem.")
		return
	box.closed.connect(_on_box_closed)


## Põe `dialogue` na fila e devolve o sinal de quando ele terminar, para o roteiro esperar
## com `await`. `dialogue_id` é o nome que o sinal leva. Abre na hora se a caixa está livre.
func enqueue(dialogue: DialogueScript, dialogue_id: StringName) -> Signal:
	var request := Request.new()
	request.dialogue = dialogue
	request.dialogue_id = dialogue_id
	_pending.append(request)
	_advance()
	return request.ended


## Diz se há conversa aberta ou esperando a vez.
func is_busy() -> bool:
	return _current != null or not _pending.is_empty() or _failing > 0


## Quantas conversas esperam a vez (sem contar a aberta).
func pending_count() -> int:
	return _pending.size()


## Só roda enquanto um pedido espera um menu fechar. O(1).
func _process(_delta: float) -> void:
	_advance()


# Abre o próximo pedido, se a caixa está livre e nenhum menu segura a pausa. Os que não
# abrem terminam no quadro seguinte. O(n) nos pedidos que não abrem.
func _advance() -> void:
	while _current == null and not _pending.is_empty():
		if box != null and (box.is_open() or GamePause.is_paused()):
			set_process(true)
			return
		var request: Request = _pending.pop_front()
		if _open(request):
			_current = request
		else:
			_failing += 1
			_end_unopened.call_deferred(request)
	set_process(false)


func _open(request: Request) -> bool:
	if box == null or request.dialogue == null or request.dialogue.is_empty():
		return false
	return box.open(request.dialogue, Story.state)


func _end_unopened(request: Request) -> void:
	_failing -= 1
	_end(request)


func _end(request: Request) -> void:
	finished.emit(request.dialogue_id)
	request.ended.emit(request.dialogue_id)
	if not is_busy():
		idle.emit()


# A caixa fechou: termina a conversa da vez e abre a próxima. Quem esperava pode pedir
# outra conversa ao voltar; ela entra no fim da fila.
func _on_box_closed(_dialogue_id: StringName) -> void:
	if _current == null:
		return
	var request := _current
	_current = null
	_end(request)
	_advance()
