class_name CraftStationInfo
extends RefCounted
## Uma estação de crafting comum (CR11), como o arquivo de receitas a descreve: o nome, a
## ferramenta que ela exige e o que o protagonista diz quando falta alguma coisa.

var id: StringName
var display_name: String = ""
## A ferramenta exigida, pelo `id` (a frigideira no fogão). Vazio: nenhuma.
var tool: StringName = &""
var empty_line: String = ""
var missing_tool_line: String = ""


func needs_tool() -> bool:
	return not String(tool).is_empty()
