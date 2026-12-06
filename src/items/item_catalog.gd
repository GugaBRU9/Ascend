class_name ItemCatalog
extends RefCounted
## Os itens que o jogo conhece, pelo `id`. Lidos uma vez de `data/items`.
##
## A lista de arquivos é fixa, em vez de vir da leitura da pasta, para valer igual no
## projeto e no jogo exportado. Um arquivo ausente ou com valores inválidos fica de fora,
## com o motivo no log.

const PATHS: Array[String] = [
	"res://data/items/analgesico.tres",
	"res://data/items/anti_inflamatorio.tres",
	"res://data/items/gaze.tres",
	"res://data/items/atadura.tres",
	"res://data/items/soro.tres",
	"res://data/items/pomada_queimadura.tres",
	"res://data/items/curativo.tres",
	"res://data/items/garrafa_agua.tres",
	"res://data/items/isotonico.tres",
	"res://data/items/panela.tres",
	"res://data/items/balde.tres",
	"res://data/items/barra_cereal.tres",
]

static var _items: Dictionary = {}
static var _loaded: bool = false


## O item com este `id`, ou `null` se o jogo não o conhece.
static func find(id: StringName) -> ItemData:
	_ensure_loaded()
	return _items.get(id) as ItemData


## Todos os itens, na ordem da lista de arquivos.
static func all() -> Array[ItemData]:
	_ensure_loaded()
	var items: Array[ItemData] = []
	for item: ItemData in _items.values():
		items.append(item)
	return items


## O nome de um item pelo `id`; o próprio `id` se o jogo não o conhece.
static func name_of(id: StringName) -> String:
	var item := find(id)
	return item.display_name if item != null else String(id)


# O(n), uma vez só, com n arquivos.
static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for path: String in PATHS:
		var item := load(path) as ItemData
		if item == null:
			GameLog.error("itens", "Não foi possível ler o item em %s." % path)
			continue
		var problems := item.validate()
		if _items.has(item.id):
			problems.append("id repetido")
		if not problems.is_empty():
			GameLog.error("itens", "Item recusado em %s: %s." % [path, "; ".join(problems)])
			continue
		_items[item.id] = item
