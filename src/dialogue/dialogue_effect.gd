class_name DialogueEffect
extends RefCounted
## O que uma fala ou uma escolha muda na história (RF14.4 e CP05): marcos ligados e
## desligados e a confiança dos companheiros.
##
## Classe de dados lida do arquivo de diálogo.

var set_flags: Array[StringName] = []
var clear_flags: Array[StringName] = []
## Nome do companheiro -> quanto a confiança muda (inteiro).
var trust: Dictionary = {}


func is_empty() -> bool:
	return set_flags.is_empty() and clear_flags.is_empty() and trust.is_empty()


## Aplica as mudanças ao estado da história. O(n) nas mudanças.
func apply(state: StoryState) -> void:
	for flag: StringName in set_flags:
		state.set_flag(flag)
	for flag: StringName in clear_flags:
		state.clear_flag(flag)
	for companion: StringName in trust:
		state.add_trust(companion, trust[companion] as int)
