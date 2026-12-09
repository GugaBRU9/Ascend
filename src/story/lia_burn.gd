class_name LiaBurn
extends RefCounted
## A queimadura nas mãos da Lia, da maçaneta quente do laboratório (cena 4). Ela entra no
## grupo já queimada, e a ferida é de verdade (`Injury.Kind.BURN`): a pomada da farmácia a
## trata, e o cerco pede para tratar o companheiro.
##
## Uma vez só por jogo: a marca da história impede de queimar de novo depois de tratada.
## Saves de antes desta regra recebem a queimadura ao chegar em casa, à tarde.

## Marca da história posta quando a queimadura foi aplicada.
const FLAG: StringName = &"lia_queimada"


## Queima as mãos de `survivor` (a Lia), se ainda não foi feito nesta história. Devolve
## verdadeiro se queimou agora. O(1).
static func apply(survivor: Survivor, state: StoryState) -> bool:
	if survivor == null or state == null or state.has_flag(FLAG):
		return false
	state.set_flag(FLAG)
	return survivor.injuries.add(Injury.Kind.BURN)
