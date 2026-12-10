class_name Crowbar
extends RefCounted
## O pé de cabra, a única arma do prólogo. O protagonista começa o jogo de mão vazia: ele
## só ataca depois de pegar o pé de cabra no chão do estacionamento (cena 5), ao lado do
## buraco na grade.
##
## Saves de antes desta regra guardavam a escolha do resgate (quem ficou com ele) ou a
## devolução pelo Caio na avenida: as duas marcas continuam valendo. Fora do prólogo (o
## bairro e a sala de testes), ele já está na mão.

## Marca da história posta quando o protagonista pega o pé de cabra.
const FLAG: StringName = &"tem_pe_de_cabra"
## Marcas dos saves antigos que também deixavam o pé de cabra na mão dele.
const LEGACY_FLAGS: Array[StringName] = [&"ficou_com_pe_de_cabra", &"pe_de_cabra_devolvido"]


## Diz se o protagonista está com o pé de cabra em `place`, com a história `state`. O(1).
static func is_held(place: StringName, state: StoryState) -> bool:
	if state != null:
		if state.has_flag(FLAG):
			return true
		for flag: StringName in LEGACY_FLAGS:
			if state.has_flag(flag):
				return true
	return not Places.is_prologue(place)
