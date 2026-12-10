class_name Exit
extends Interactable
## Uma saída para outro lugar: uma porta, uma escada, o ônibus. Interagir leva o grupo à
## entrada `target_entry` do lugar `target_place`.
##
## Enquanto falta o marco `required_flag` da história, ou com `locked` ligado pelo roteiro,
## a saída não leva a lugar nenhum: o protagonista diz `locked_comment` numa conversa.

## Pedido de levar o grupo; quem atende é o `GameLevel`, depois da conversa em curso.
signal travel_requested(place: StringName, entry: StringName)
## Pedido de conversa com o comentário do protagonista; quem atende é o `GameLevel`.
signal remarked(lines: Array[DialogueLine])

@export var target_place: StringName = &""
@export var target_entry: StringName = EntryPoint.START
## O marco que libera a saída. Vazio: liberada.
@export var required_flag: StringName = &""
@export var locked: bool = false
@export_multiline var locked_comment: String = "Ainda não."
## O que o protagonista diz ao sair, numa conversa antes da troca de lugar. Vazio: nada.
@export_multiline var leave_comment: String = ""


func _init() -> void:
	super()
	interacted.connect(_on_interacted)


## Diz se a saída leva a algum lugar agora.
func is_open() -> bool:
	if locked or target_place == &"":
		return false
	return required_flag == &"" or Story.state.has_flag(required_flag)


func _on_interacted(_by: Player) -> void:
	if not is_open():
		_remark(locked_comment)
		return
	_remark(leave_comment)
	travel_requested.emit(target_place, target_entry)


func _remark(text: String) -> void:
	if text.is_empty():
		return
	var lines: Array[DialogueLine] = [DialogueLine.of(Player.SURVIVOR_NAME, text)]
	remarked.emit(lines)
