class_name Places
extends RefCounted
## Os lugares jogáveis e a cena de cada um. Um save guarda o `id` do lugar; o caminho da
## cena só existe aqui, então um save não aponta para arquivo nenhum.

## Onde o prólogo jogável começa: a cena 1, no apartamento. É também o lugar de um save
## que perdeu o dele.
const START: StringName = &"apartamento"
## A abertura a frio (cena 0): o "Novo jogo" passa por ela antes do apartamento. Ela não
## salva, então nenhum save volta para ela.
const COLD_OPEN: StringName = &"abertura"
## A sala de testes, onde ficaram os saves de antes dos lugares existirem.
const TEST_ROOM: StringName = &"sala_de_testes"
const SCENES: Dictionary = {
	&"abertura": "res://src/places/abertura.tscn",
	&"apartamento": "res://src/places/apartamento.tscn",
	&"predio": "res://src/places/predio.tscn",
	&"rua_de_casa": "res://src/places/rua_de_casa.tscn",
	&"instituto": "res://src/places/instituto.tscn",
	&"sala_de_prova": "res://src/places/sala_de_prova.tscn",
	&"instituto_queda": "res://src/places/instituto_queda.tscn",
	&"estacionamento": "res://src/places/estacionamento.tscn",
	&"avenida": "res://src/places/avenida.tscn",
	&"ruas_de_tras": "res://src/places/ruas_de_tras.tscn",
	&"rua_de_casa_tarde": "res://src/places/rua_de_casa_tarde.tscn",
	&"predio_tarde": "res://src/places/predio_tarde.tscn",
	&"apartamento_tarde": "res://src/places/apartamento_tarde.tscn",
	&"predio_manha": "res://src/places/predio_manha.tscn",
	&"rua_de_casa_manha": "res://src/places/rua_de_casa_manha.tscn",
	&"farmacia": "res://src/places/farmacia.tscn",
	&"rua_de_casa_cerco": "res://src/places/rua_de_casa_cerco.tscn",
	&"predio_cerco": "res://src/places/predio_cerco.tscn",
	&"apartamento_cerco": "res://src/places/apartamento_cerco.tscn",
	&"predio_surto": "res://src/places/predio_surto.tscn",
	&"terraco": "res://src/places/terraco.tscn",
	&"bairro": "res://src/places/bairro.tscn",
	&"sala_de_testes": "res://src/world/test_arena.tscn",
}
## Os lugares de depois do prólogo e a sala de testes: neles a mancha já despertou.
const AFTER_PROLOGUE: Array[StringName] = [&"bairro", &"sala_de_testes"]


static func has(place: StringName) -> bool:
	return SCENES.has(place)


## Verdadeiro para um lugar do prólogo (cenas 0 a 11).
static func is_prologue(place: StringName) -> bool:
	return SCENES.has(place) and not AFTER_PROLOGUE.has(place)


## O caminho da cena do lugar, ou vazio se ele não existe.
static func path_of(place: StringName) -> String:
	return SCENES.get(place, "") as String
