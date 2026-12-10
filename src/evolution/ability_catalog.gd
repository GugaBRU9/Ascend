class_name AbilityCatalog
extends RefCounted
## As habilidades do jogo (RF12.4): seis nesta versão, uma por tipo de Velocidade, Força,
## Fogo, Energia, Água e Terra. Lidas de uma lista fixa de arquivos, uma vez só; um
## arquivo inválido fica de fora, com o motivo no log.

const PATHS: Array[String] = [
	"res://data/evolution/habilidades/disparada.tres",
	"res://data/evolution/habilidades/pancada.tres",
	"res://data/evolution/habilidades/labareda.tres",
	"res://data/evolution/habilidades/descarga.tres",
	"res://data/evolution/habilidades/mare.tres",
	"res://data/evolution/habilidades/tremor.tres",
]

static var _all: Array[AbilityData] = []
static var _by_id: Dictionary = {}
static var _loaded: bool = false


## A habilidade `id`, ou `null`. O(1).
static func find(id: StringName) -> AbilityData:
	_ensure_loaded()
	return _by_id.get(id) as AbilityData


## Todas, na ordem da lista. O(1).
static func all() -> Array[AbilityData]:
	_ensure_loaded()
	return _all


## A habilidade que o tipo `kind` libera, ou `null`. O(n), com n = 6.
static func for_type(kind: int) -> AbilityData:
	for ability: AbilityData in all():
		if ability.type() == kind:
			return ability
	return null


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for path: String in PATHS:
		var ability := load(path) as AbilityData if ResourceLoader.exists(path) else null
		if ability == null:
			GameLog.error("evolucao", "Habilidade não encontrada: %s." % path)
			continue
		var problems := ability.validate()
		if _by_id.has(ability.id):
			problems.append("id repetido")
		if not problems.is_empty():
			GameLog.error("evolucao", "%s recusada: %s." % [path, ", ".join(problems)])
			continue
		_all.append(ability)
		_by_id[ability.id] = ability
