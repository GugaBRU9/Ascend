class_name Awakening
extends RefCounted
## O despertar da mancha, no terraço (cena 11). Antes dele o protagonista é uma pessoa
## comum: sem experiência, sem nível, sem fragmentos e sem a aba Evolução. Depois, a
## mancha sente o pó endurecido nos infectados (os fragmentos) e cresce com ele (RF09).
##
## Fora do prólogo (o bairro e a sala de testes) ela já despertou, inclusive em saves de
## antes desta regra existir.

## Marca da história posta quando a mancha desperta.
const FLAG: StringName = &"mancha_desperta"


## Diz se a mancha já despertou para quem está em `place` com a história `state`.
static func is_awake(place: StringName, state: StoryState) -> bool:
	if state != null and state.has_flag(FLAG):
		return true
	return not Places.is_prologue(place)
