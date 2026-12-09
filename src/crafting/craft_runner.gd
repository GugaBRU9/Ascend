class_name CraftRunner
extends RefCounted
## Aplica uma tentativa de crafting às mochilas do grupo (CR05, CR09 a CR11).
##
## Regra pura. Uma receita gasta uma unidade de cada ingrediente (nunca a ferramenta) e
## põe o item feito na primeira mochila do grupo com espaço; sem espaço, nada é gasto.
## Uma combinação errada não gasta nada numa área de tutorial; fora dela, os ingredientes
## se perdem (CR10). Toda receita feita pela primeira vez vai para o catálogo.

const NO_SPACE_LINE: String = "Não cabe mais nada nas mochilas."
const MISSING_LINE: String = "Não tenho mais %s."
const ARROW: String = " → "


## Tenta juntar `selection` na estação `station_id` do livro `book`. `group` são as fichas
## do grupo, o protagonista primeiro. `tool_at_station` diz que a ferramenta já está na
## estação (a frigideira no fogão de casa). O(r·k! + g·n), com g pessoas e n espaços.
static func craft(
	book: CraftBook,
	station_id: StringName,
	tutorial: bool,
	selection: Array[ItemData],
	group: Array[Survivor],
	state: StoryState,
	tool_at_station: bool = false
) -> CraftOutcome:
	for item: ItemData in selection:
		if _group_count(item.id, group) <= 0:
			var missing := CraftOutcome.new()
			missing.line = MISSING_LINE % item.display_name.to_lower()
			return missing
	var info := book.station(station_id)
	var tool_available := (
		info != null
		and info.needs_tool()
		and (tool_at_station or _group_count(info.tool, group) > 0)
	)
	var outcome := book.evaluate(station_id, selection, tool_available)
	if outcome.rule != null and not String(outcome.rule.flag).is_empty() and state != null:
		state.set_flag(outcome.rule.flag)
	if outcome.is_made():
		return _make(outcome, info, group, state)
	if outcome.can_waste and not tutorial and not outcome.consumes.is_empty():
		for item: ItemData in outcome.consumes:
			_take(item.id, group)
		outcome.wasted = true
	return outcome


static func _make(
	outcome: CraftOutcome, info: CraftStationInfo, group: Array[Survivor], state: StoryState
) -> CraftOutcome:
	if outcome.result == null:
		GameLog.error("crafting", "Receita sem item: %s." % outcome.rule.id)
		outcome.kind = CraftOutcome.Kind.FAILED
		return outcome
	var taken: Array[Backpack] = []
	for item: ItemData in outcome.consumes:
		taken.append(_take(item.id, group))
	if _give(outcome.result, group) == 0:
		# Devolve o que saiu: os espaços liberados agora estão vagos de novo.
		for index: int in outcome.consumes.size():
			if taken[index] != null:
				taken[index].add(outcome.consumes[index])
		outcome.kind = CraftOutcome.Kind.FAILED
		outcome.line = NO_SPACE_LINE
		return outcome
	var names := PackedStringArray()
	for item: ItemData in outcome.consumes:
		names.append(item.display_name)
	outcome.catalog_text = (
		"%s: %s%s%s" % [info.display_name, " + ".join(names), ARROW, outcome.result.display_name]
	)
	if state != null:
		outcome.discovered = state.discover(outcome.rule.id, outcome.catalog_text)
	return outcome


static func _group_count(item_id: StringName, group: Array[Survivor]) -> int:
	var total := 0
	for survivor: Survivor in group:
		total += survivor.backpack.count_of(item_id)
	return total


# Tira uma unidade da primeira mochila que tiver o item. Devolve a mochila, ou `null`.
static func _take(item_id: StringName, group: Array[Survivor]) -> Backpack:
	for survivor: Survivor in group:
		if survivor.backpack.remove_item(item_id, 1) == 1:
			return survivor.backpack
	return null


static func _give(item: ItemData, group: Array[Survivor]) -> int:
	for survivor: Survivor in group:
		if survivor.backpack.add(item) == 1:
			return 1
	return 0
