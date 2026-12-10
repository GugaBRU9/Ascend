class_name DialogueCondition
extends RefCounted
## Condição para uma fala ou uma opção aparecer (RF14.4 e CP05): marcos da história,
## escolhas já feitas e o nível de confiança de um companheiro.
##
## Classe de dados lida do arquivo de diálogo. Sem nenhuma exigência, vale sempre.

var flags: Array[StringName] = []
var not_flags: Array[StringName] = []
## Nome do companheiro -> nível mínimo de confiança (`StoryState.TrustLevel`).
var trust_at_least: Dictionary = {}
## Nome do companheiro -> nível máximo de confiança.
var trust_at_most: Dictionary = {}
## Pares [diálogo, escolha] que precisam ter sido feitos.
var chose: Array[PackedStringArray] = []


## Diz se a condição vale no estado atual da história. O(n) nas exigências.
func is_met(state: StoryState) -> bool:
	for flag: StringName in flags:
		if not state.has_flag(flag):
			return false
	for flag: StringName in not_flags:
		if state.has_flag(flag):
			return false
	for companion: StringName in trust_at_least:
		if state.trust_level(companion) < (trust_at_least[companion] as int):
			return false
	for companion: StringName in trust_at_most:
		if state.trust_level(companion) > (trust_at_most[companion] as int):
			return false
	for pair: PackedStringArray in chose:
		if not state.chose(StringName(pair[0]), StringName(pair[1])):
			return false
	return true
