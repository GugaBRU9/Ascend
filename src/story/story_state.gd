class_name StoryState
extends RefCounted
## O que a história guarda sobre o jogador (RF14.4, RF02.1 e CP05): as escolhas feitas, os
## marcos alcançados e a confiança de cada companheiro.
##
## Regra pura, sem nó. A confiança é um número inteiro que nunca aparece na tela: as falas
## e as opções mudam conforme o nível dela (baixa, neutra ou alta). `to_dict` e `from_dict`
## servem ao salvamento (etapa 9).

signal changed

enum TrustLevel { LOW, NEUTRAL, HIGH }

const TRUST_MIN: int = -5
const TRUST_MAX: int = 5
const MAX_DISCOVERY_LENGTH: int = 120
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
	if String(discovery_id).is_empty() or _discoveries.has(discovery_id):
		return false
	_discoveries[discovery_id] = text.left(MAX_DISCOVERY_LENGTH)
	changed.emit()
	return true


func has_discovery(discovery_id: StringName) -> bool:
	return _discoveries.has(discovery_id)


## Os textos do catálogo, na ordem em que foram descobertos.
func discoveries() -> PackedStringArray:
	var texts := PackedStringArray()
	for discovery_id: StringName in _discoveries:
		texts.append(_discoveries[discovery_id] as String)
	return texts


## Copia o estado para um dicionário só com tipos simples, pronto para virar JSON.
func to_dict() -> Dictionary:
	var flags: Array[String] = []
	for flag: StringName in _flags:
		flags.append(String(flag))
	flags.sort()
	var trust := {}
	for companion: StringName in _trust:
		trust[String(companion)] = _trust[companion]
	var found: Array[Dictionary] = []
	for discovery_id: StringName in _discoveries:
		found.append({"id": String(discovery_id), "text": _discoveries[discovery_id]})
	return {
		"flags": flags, "trust": trust, "choices": _choices.duplicate(true), "discoveries": found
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
	var found: Variant = data.get("discoveries", [])
	if found is Array:
		for entry: Variant in found:
			var item := entry as Dictionary if entry is Dictionary else {}
			if item.get("id") is String and item.get("text") is String:
				state.discover(StringName(item["id"] as String), item["text"] as String)
			else:
				problems.append("descoberta inválida ignorada")
	else:
		problems.append("'discoveries' não é uma lista")
	return state


static func _is_choice_entry(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var choice := entry as Dictionary
	return choice.get("dialogue") is String and choice.get("choice") is String
