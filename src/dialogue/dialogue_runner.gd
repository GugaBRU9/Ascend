class_name DialogueRunner
extends RefCounted
## Conduz um diálogo (RF14.3 e RF14.4): mostra uma fala de cada vez, oferece as opções que
## valem no estado atual da história e aplica o que cada escolha muda.
##
## Regra pura, sem nó nem tela. A caixa de diálogo escuta os sinais e chama `advance` e
## `choose`.

signal line_shown(line: DialogueLine)
signal choices_shown(choices: Array[DialogueChoice])
signal finished

## Limite de trechos seguidos sem nenhuma fala, para um arquivo com um laço não travar o
## jogo.
const MAX_SILENT_STEPS: int = 64

var _script: DialogueScript
var _state: StoryState
var _lines: Array[DialogueLine] = []
var _line_index: int = -1
var _node: DialogueNode
var _choices: Array[DialogueChoice] = []
var _active: bool = false


## Começa o diálogo e mostra a primeira fala. Devolve falso se não há o que mostrar.
func start(dialogue: DialogueScript, state: StoryState) -> bool:
	if dialogue == null or state == null or not dialogue.has_node(dialogue.start):
		return false
	_script = dialogue
	_state = state
	_active = true
	_choices.clear()
	_enter(dialogue.start)
	return _active


func is_active() -> bool:
	return _active


## Nome do diálogo em curso, ou vazio.
func script_id() -> StringName:
	return _script.id if _script != null else &""


## Verdadeiro enquanto o diálogo espera uma escolha.
func is_choosing() -> bool:
	return _active and not _choices.is_empty()


## As opções oferecidas agora; vazia quando não há escolha pendente.
func choices() -> Array[DialogueChoice]:
	return _choices


## Passa para a fala seguinte. No fim do trecho, oferece as opções, segue para o próximo
## trecho ou termina. Não faz nada enquanto há uma escolha pendente.
func advance() -> void:
	if not _active or is_choosing():
		return
	_step(0)


## Faz a escolha de número `index` entre as oferecidas. Registra a escolha na história,
## aplica o que ela muda e segue. Devolve falso se o número não vale.
func choose(index: int) -> bool:
	if not is_choosing() or index < 0 or index >= _choices.size():
		return false
	var choice := _choices[index]
	_choices = []
	_state.record_choice(_script.id, choice.id)
	if choice.effect != null:
		choice.effect.apply(_state)
	if choice.next.is_empty():
		_finish()
	else:
		_enter(choice.next)
	return true


func _enter(node_id: String, silent_steps: int = 0) -> void:
	_node = _script.node(node_id)
	if _node == null:
		_finish()
		return
	if _node.effect != null:
		_node.effect.apply(_state)
	_lines.clear()
	for line: DialogueLine in _node.lines:
		if line.condition == null or line.condition.is_met(_state):
			_lines.append(line)
	_line_index = -1
	_step(silent_steps)


func _step(silent_steps: int) -> void:
	_line_index += 1
	if _line_index < _lines.size():
		line_shown.emit(_lines[_line_index])
		return
	var offered: Array[DialogueChoice] = []
	for choice: DialogueChoice in _node.choices:
		if choice.condition == null or choice.condition.is_met(_state):
			offered.append(choice)
	if not offered.is_empty():
		_choices = offered
		choices_shown.emit(_choices)
	elif _node.next.is_empty() or silent_steps >= MAX_SILENT_STEPS:
		_finish()
	else:
		_enter(_node.next, silent_steps + 1)


func _finish() -> void:
	if not _active:
		return
	_active = false
	_choices = []
	finished.emit()
