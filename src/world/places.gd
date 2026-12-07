class_name Places
extends RefCounted
## Os lugares jogáveis e a cena de cada um. Um save guarda o `id` do lugar; o caminho da
## cena só existe aqui, então um save não aponta para arquivo nenhum.

## Onde o "Novo jogo" começa: a cena 1 do prólogo.
const START: StringName = &"apartamento"
## A sala de testes, onde ficaram os saves de antes dos lugares existirem.
const TEST_ROOM: StringName = &"sala_de_testes"
const SCENES: Dictionary = {
	&"apartamento": "res://src/places/apartamento.tscn",
	&"predio": "res://src/places/predio.tscn",
	&"rua_de_casa": "res://src/places/rua_de_casa.tscn",
	&"sala_de_testes": "res://src/world/test_arena.tscn",
}


static func has(place: StringName) -> bool:
	return SCENES.has(place)


## O caminho da cena do lugar, ou vazio se ele não existe.
static func path_of(place: StringName) -> String:
	return SCENES.get(place, "") as String
