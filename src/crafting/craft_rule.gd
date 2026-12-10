class_name CraftRule
extends RefCounted
## Uma regra do crafting comum (CR09 e CR11): uma combinação, onde ela vale e o que dá.
##
## Classe de dados, montada pelo `CraftBook` a partir do arquivo. Uma regra `CONTAINS`
## vale quando a seleção tem qualquer um dos itens dela (o pote de café vazio estraga
## qualquer combinação); uma regra `EXACT` vale quando a seleção é exatamente a do padrão,
## em qualquer ordem. Um item do padrão começado por "#" é uma marca (`ItemData.tags`).

enum Match { EXACT, CONTAINS }

const TAG_PREFIX: String = "#"

var id: StringName
var stations: PackedStringArray = PackedStringArray()
var match_kind: Match = Match.EXACT
var pattern: PackedStringArray = PackedStringArray()
## O item feito, pelo `id`. Vazio: a regra é uma falha explicada.
var result: StringName = &""
## O que o protagonista diz (CR09). Numa receita, um comentário opcional.
var line: String = ""
## Marco da história que a regra registra, mesmo quando falha (tentar fazer o café).
var flag: StringName = &""


func is_recipe() -> bool:
	return not String(result).is_empty()


func applies_to(station_id: StringName) -> bool:
	return stations.has(String(station_id))


## Diz se `item` serve no lugar de um item do padrão: pelo `id` ou pela marca. O(t), com
## t marcas do item.
static func token_matches(token: String, item: ItemData) -> bool:
	if token.begins_with(TAG_PREFIX):
		return item.tags.has(token.substr(TAG_PREFIX.length()))
	return String(item.id) == token
