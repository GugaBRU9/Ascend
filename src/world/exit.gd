class_name Exit
extends Interactable
## Uma saída para outro lugar: uma porta, uma escada, o ônibus. Interagir leva o grupo à
## entrada `target_entry` do lugar `target_place`.
##
## Enquanto falta o marco `required_flag` da história, ou com `locked` ligado pelo roteiro,
## a saída não leva a lugar nenhum: o protagonista diz `locked_comment` num balão.

## Pedido de levar o grupo; quem atende é o `GameLevel`.
signal travel_requested(place: StringName, entry: StringName)

@export var target_place: StringName = &""
@export var target_entry: StringName = EntryPoint.START
## O marco que libera a saída. Vazio: liberada.
@export var required_flag: StringName = &""
@export var locked: bool = false
@export_multiline var locked_comment: String = "Ainda não."
## O que o protagonista diz ao sair, num balão. Vazio: nada.
@export_multiline var leave_comment: String = ""


func _init() -> void:
	super()
	interacted.connect(_on_interacted)


## Diz se a saída leva a algum lugar agora.
func is_open() -> bool:
	if locked or target_place == &"":
		return false
	return required_flag == &"" or Story.state.has_flag(required_flag)


func _on_interacted(by: Player) -> void:
	if not is_open():
		SpeechBubble.say_on(by, locked_comment)
		return
	if not leave_comment.is_empty():
		SpeechBubble.say_on(by, leave_comment)
	travel_requested.emit(target_place, target_entry)
