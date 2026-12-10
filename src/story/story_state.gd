class_name StoryState
extends RefCounted
## O que a história guarda sobre o jogador (RF14.4, RF02.1 e CP05): as escolhas feitas, os
## marcos alcançados, a confiança de cada companheiro, os lugares visitados (aba Mapa), as
## pessoas conhecidas (aba Diário, RF13) e o que foi guardado nos armazéns do cenário (a
## geladeira e o armário de casa), que valem em todas as versões do lugar.
##
## Regra pura, sem nó. A confiança é um número inteiro que nunca aparece na tela: as falas
## e as opções mudam conforme o nível dela (baixa, neutra ou alta). `to_dict` e `from_dict`
## servem ao salvamento (etapa 9).

signal changed

enum TrustLevel { LOW, NEUTRAL, HIGH }

const TRUST_MIN: int = -5
const TRUST_MAX: int = 5
const MAX_DISCOVERY_LENGTH: int = 120
## Tamanho máximo do nome de um lugar ou de uma pessoa guardado na história.
const MAX_NAME_LENGTH: int = 48
## Limites dos armazéns lidos de um save: quantos e o tamanho do `id` de cada um.
const MAX_STORAGES: int = 32
const MAX_STORAGE_ID_LENGTH: int = 64
## A confiança é baixa até este valor e alta a partir de `TRUST_HIGH_FROM`.
const TRUST_LOW_UNTIL: int = -2
const TRUST_HIGH_FROM: int = 2
## Nomes dos níveis nos arquivos de diálogo.
const TRUST_LEVEL_NAMES: Dictionary = {
	"baixa": TrustLevel.LOW,
	"neutra": TrustLevel.NEUTRAL,
	"alta": TrustLevel.HIGH,
}

var _flags: Dictionary = {}
var _trust: Dictionary = {}
var _choices: Array[Dictionary] = []
# O catálogo de descobertas (CR05): o `id` de cada combinação e o texto, na ordem.
var _discoveries: Dictionary = {}
# Os lugares visitados e as pessoas conhecidas: o `id` de cada um e o nome, na ordem.
var _places: Dictionary = {}
var _people: Dictionary = {}
# Os armazéns do cenário: o `id` de cada um e o que ele guarda (uma `Backpack`).
var _storages: Dictionary = {}


## Marca um marco da história (por exemplo, "professor_resgatado").
func set_flag(flag: StringName) -> void:
	if _flags.has(flag):
		return
	_flags[flag] = true
	changed.emit()


func clear_flag(flag: StringName) -> void:
	if _flags.erase(flag):
		changed.emit()


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


## Soma `delta` à confiança de um companheiro, dentro dos limites.
func add_trust(companion: StringName, delta: int) -> void:
	var before := trust_of(companion)
	var after := clampi(before + delta, TRUST_MIN, TRUST_MAX)
	_trust[companion] = after
	if after != before:
		changed.emit()


func trust_of(companion: StringName) -> int:
	return _trust.get(companion, 0)


func trust_level(companion: StringName) -> TrustLevel:
	var trust := trust_of(companion)
	if trust <= TRUST_LOW_UNTIL:
		return TrustLevel.LOW
	if trust >= TRUST_HIGH_FROM:
		return TrustLevel.HIGH
	return TrustLevel.NEUTRAL


## Registra uma escolha feita num diálogo (RF14.4). Fica guardada na ordem em que foi feita.
func record_choice(dialogue: StringName, choice: StringName) -> void:
	_choices.append({"dialogue": String(dialogue), "choice": String(choice)})
	changed.emit()


## Diz se uma escolha já foi feita. O(n) nas escolhas registradas.
func chose(dialogue: StringName, choice: StringName) -> bool:
	for entry: Dictionary in _choices:
		if entry["dialogue"] == String(dialogue) and entry["choice"] == String(choice):
			return true
	return false


func choice_count() -> int:
	return _choices.size()


## Registra uma combinação descoberta no catálogo (CR05). Devolve falso se ela já estava.
func discover(discovery_id: StringName, text: String) -> bool:
	return _record(_discoveries, discovery_id, text, MAX_DISCOVERY_LENGTH)


func has_discovery(discovery_id: StringName) -> bool:
	return _discoveries.has(discovery_id)


## Os textos do catálogo, na ordem em que foram descobertos.
func discoveries() -> PackedStringArray:
	return _names_of(_discoveries)


## Registra a primeira visita a um lugar (aba Mapa). Devolve falso se ele já estava.
func visit(place_id: StringName, place_name: String) -> bool:
	return _record(_places, place_id, place_name, MAX_NAME_LENGTH)


func has_visited(place_id: StringName) -> bool:
	return _places.has(place_id)


## Os nomes dos lugares visitados, na ordem da primeira visita.
func visited_places() -> PackedStringArray:
	return _names_of(_places)


## Registra alguém que o protagonista conheceu (aba Diário, RF13). Falso se já conhecia.
func meet(person_id: StringName, person_name: String) -> bool:
	return _record(_people, person_id, person_name, MAX_NAME_LENGTH)


func has_met(person_id: StringName) -> bool:
	return _people.has(person_id)


## Os nomes das pessoas conhecidas, na ordem em que apareceram.
func people() -> PackedStringArray:
	return _names_of(_people)


## O que o armazém `storage_id` guarda. Criado vazio na primeira vez; mudar o que ele
## guarda avisa `changed`, para o salvamento e para quem acompanha a história.
func storage(storage_id: StringName) -> Backpack:
	if _storages.has(storage_id):
		return _storages[storage_id] as Backpack
	var box := Backpack.new()
	box.changed.connect(changed.emit)
	_storages[storage_id] = box
	return box


## Copia o estado para um dicionário só com tipos simples, pronto para virar JSON.
func to_dict() -> Dictionary:
	var flags: Array[String] = []
	for flag: StringName in _flags:
		flags.append(String(flag))
	flags.sort()
	var trust := {}
	for companion: StringName in _trust:
		trust[String(companion)] = _trust[companion]
	return {
		"flags": flags,
		"trust": trust,
		"choices": _choices.duplicate(true),
		"discoveries": _records_to_list(_discoveries),
		"places": _records_to_list(_places),
		"people": _records_to_list(_people),
		"storages": _storages_to_dict(),
	}


## Monta o estado a partir de um dicionário salvo. Entradas com o tipo errado são
## ignoradas e listadas em `problems`, em vez de derrubar o carregamento.
static func from_dict(
	data: Dictionary, problems: PackedStringArray = PackedStringArray()
) -> StoryState:
	var state := StoryState.new()
	var flags: Variant = data.get("flags", [])
	if flags is Array:
		for flag: Variant in flags:
			if flag is String and not (flag as String).is_empty():
				state._flags[StringName(flag as String)] = true
			else:
				problems.append("marco inválido ignorado")
	else:
		problems.append("'flags' não é uma lista")
	var trust: Variant = data.get("trust", {})
	if trust is Dictionary:
		for companion: Variant in trust:
			var value: Variant = (trust as Dictionary)[companion]
			if companion is String and (value is int or value is float):
				state._trust[StringName(companion as String)] = clampi(
					int(value), TRUST_MIN, TRUST_MAX
				)
			else:
				problems.append("confiança inválida ignorada")
	else:
		problems.append("'trust' não é um dicionário")
	var choices: Variant = data.get("choices", [])
	if choices is Array:
		for entry: Variant in choices:
			if _is_choice_entry(entry):
				var choice := entry as Dictionary
				state._choices.append(
					{"dialogue": choice["dialogue"] as String, "choice": choice["choice"] as String}
				)
			else:
				problems.append("escolha inválida ignorada")
	else:
		problems.append("'choices' não é uma lista")
	_read_records(data, "discoveries", problems, state._discoveries, MAX_DISCOVERY_LENGTH)
	# Saves de antes dos lugares e das pessoas não têm essas listas: ficam vazias.
	_read_records(data, "places", problems, state._places, MAX_NAME_LENGTH)
	_read_records(data, "people", problems, state._people, MAX_NAME_LENGTH)
	state._read_storages(data.get("storages", {}), problems)
	return state


func _storages_to_dict() -> Dictionary:
	var result := {}
	for storage_id: StringName in _storages:
		var box := _storages[storage_id] as Backpack
		if not box.is_empty():
			result[String(storage_id)] = box.to_list()
	return result


# Saves de antes dos armazéns não têm a chave: ficam todos vazios. Um `id` inválido ou um
# armazém a mais é ignorado e listado em `problems`.
func _read_storages(data: Variant, problems: PackedStringArray) -> void:
	if not data is Dictionary:
		problems.append("'storages' não é um dicionário")
		return
	for key: Variant in data as Dictionary:
		var valid_id := key is String and not (key as String).is_empty()
		if not valid_id or (key as String).length() > MAX_STORAGE_ID_LENGTH:
			problems.append("armazém com nome inválido ignorado")
			continue
		if _storages.size() >= MAX_STORAGES:
			problems.append("armazéns a mais ignorados")
			return
		storage(StringName(key as String)).restore((data as Dictionary)[key], problems)


static func _is_choice_entry(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var choice := entry as Dictionary
	return choice.get("dialogue") is String and choice.get("choice") is String


# Guarda `text` em `records` pelo `id`, uma vez só. Falso para `id` vazio ou repetido.
func _record(records: Dictionary, id: StringName, text: String, max_length: int) -> bool:
	if String(id).is_empty() or records.has(id):
		return false
	records[id] = text.strip_edges().left(max_length)
	changed.emit()
	return true


static func _names_of(records: Dictionary) -> PackedStringArray:
	var texts := PackedStringArray()
	for id: StringName in records:
		texts.append(records[id] as String)
	return texts


static func _records_to_list(records: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: StringName in records:
		list.append({"id": String(id), "text": records[id]})
	return list


# Lê uma lista de pares `{"id", "text"}` de `data[key]` para `records`. Uma chave ausente
# vale lista vazia; entradas com o tipo errado ficam de fora, listadas em `problems`.
static func _read_records(
	data: Dictionary, key: String, problems: PackedStringArray, records: Dictionary, max_length: int
) -> void:
	var list: Variant = data.get(key, [])
	if not list is Array:
		problems.append("'%s' não é uma lista" % key)
		return
	for entry: Variant in list:
		var item := entry as Dictionary if entry is Dictionary else {}
		var id: Variant = item.get("id")
		var text: Variant = item.get("text")
		if id is String and not (id as String).is_empty() and text is String:
			if not records.has(StringName(id as String)):
				records[StringName(id as String)] = (text as String).left(max_length)
		else:
			problems.append("entrada inválida em '%s' ignorada" % key)
