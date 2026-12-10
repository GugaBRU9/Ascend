class_name QuestData
extends Resource
## Uma missão (RF02 e RF03.4): o título, quem pediu e os passos, cada um concluído por um
## marco da história. Cada missão é um arquivo `.tres` em `data/quests`.
##
## A missão começa quando `start_flag` é marcado (quase sempre por uma escolha num
## diálogo) e termina quando o marco do último passo é marcado. Nenhum estado fica aqui: o
## progresso é só a história (`StoryState`), que o save já guarda.

const MAX_TITLE_LENGTH: int = 40
const MAX_STEP_LENGTH: int = 80

## Nome usado nos dados: minúsculo, sem acento e sem espaço.
@export var id: StringName = &""
@export var title: String = ""
## Quem pediu e onde, como aparece no Diário ("Dona Cida, na igreja da praça").
@export var giver: String = ""
## Da história principal; desligado, é uma missão secundária.
@export var main: bool = false
@export var start_flag: StringName = &""
## O texto de cada passo, na ordem.
@export var step_texts: PackedStringArray = PackedStringArray()
## O marco que conclui cada passo, na mesma ordem dos textos.
@export var step_flags: PackedStringArray = PackedStringArray()


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id vazio")
	if title.strip_edges().is_empty() or title.length() > MAX_TITLE_LENGTH:
		problems.append("título vazio ou com mais de %d letras" % MAX_TITLE_LENGTH)
	if String(start_flag).is_empty():
		problems.append("start_flag vazio")
	if step_texts.is_empty():
		problems.append("a missão não tem passos")
	if step_texts.size() != step_flags.size():
		problems.append("cada passo precisa de um texto e de um marco")
	for text: String in step_texts:
		if text.strip_edges().is_empty() or text.length() > MAX_STEP_LENGTH:
			problems.append("passo vazio ou com mais de %d letras" % MAX_STEP_LENGTH)
	for flag: String in step_flags:
		if flag.is_empty():
			problems.append("passo sem marco")
	return problems
