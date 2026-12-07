class_name ItemUse
extends RefCounted
## O que acontece ao usar um item numa pessoa do grupo (SB04, SB05 e CP06): tratar um
## ferimento ou recuperar vida.
##
## Regra pura. `plan` diz o que o uso faria, sem mudar nada, para o menu mostrar a ação
## ligada ou apagada com o motivo; `apply` faz. Tratar vem antes de curar: um item que
## trata um ferimento da pessoa é gasto no tratamento.

enum Effect { NONE, TREAT, HEAL }


## O resultado de usar um item em alguém.
class Plan:
	extends RefCounted
	var effect: Effect = Effect.NONE
	## Por que o uso não vale, quando `effect` é `NONE`.
	var reason: String = ""
	## O ferimento tratado, quando `effect` é `TREAT`.
	var injury: Injury.Kind = Injury.Kind.CUT
	## Os outros itens gastos junto no tratamento, pelo `id`.
	var extras: PackedStringArray = PackedStringArray()
	## A vida recuperada, quando `effect` é `HEAL`.
	var heal: float = 0.0


## Diz o que usar `item` em `target` faria. Os outros itens de um tratamento podem estar
## em qualquer mochila de `group`. O(f·a), com f ferimentos e a alternativas (até 4 e 2).
static func plan(item: ItemData, target: Survivor, group: Array[Survivor]) -> Plan:
	var result := Plan.new()
	if item == null or target == null:
		result.reason = "Não dá para usar."
		return result
	if target.is_down():
		result.reason = "Levante %s primeiro." % target.display_name
		return result
	if _plan_treatment(item, target, group, result):
		return result
	if item.heal_amount > 0.0:
		result.heal = minf(item.heal_amount, target.health.max_health() - target.health.current)
		if result.heal > 0.0:
			result.effect = Effect.HEAL
			result.reason = ""
		elif result.reason.is_empty():
			result.reason = "Vida cheia."
	if result.effect == Effect.NONE and result.reason.is_empty():
		result.reason = _no_use_reason(item)
	return result


## Usa uma unidade de `item`, tirada de `source`, em `target`. Devolve o que foi feito;
## com `effect` `NONE`, nada mudou.
static func apply(
	item: ItemData, source: Backpack, target: Survivor, group: Array[Survivor]
) -> Plan:
	var result := plan(item, target, group)
	if result.effect == Effect.NONE:
		return result
	if source == null or source.remove_item(item.id, 1) != 1:
		result.effect = Effect.NONE
		result.reason = "Sem %s na mochila." % item.display_name
		return result
	if result.effect == Effect.HEAL:
		result.heal = target.health.heal(item.heal_amount)
		return result
	for extra: String in result.extras:
		_take_from_group(StringName(extra), source, group)
	target.injuries.remove(result.injury)
	return result


## Uma frase curta com o que o uso fez, para o aviso na tela.
static func summary(result: Plan, target: Survivor) -> String:
	match result.effect:
		Effect.TREAT:
			return "%s: %s" % [target.display_name, Injury.treated_text(result.injury)]
		Effect.HEAL:
			return "%s: +%d de vida" % [target.display_name, roundi(result.heal)]
		_:
			return result.reason


## O que a ação faria, em poucas palavras, para aparecer ao lado dela no menu.
static func preview(result: Plan) -> String:
	match result.effect:
		Effect.TREAT:
			return "trata %s" % _lower(result.injury)
		Effect.HEAL:
			return "+%d de vida" % roundi(result.heal)
		_:
			return result.reason


# Procura um ferimento de `target` que o item trate. Se faltar outro item do tratamento,
# o motivo fica em `result.reason` e a procura continua.
static func _plan_treatment(
	item: ItemData, target: Survivor, group: Array[Survivor], result: Plan
) -> bool:
	var item_id := String(item.id)
	for kind: Injury.Kind in target.injuries.kinds():
		for alternative: PackedStringArray in Injury.treatments(kind):
			if not alternative.has(item_id):
				continue
			var extras := PackedStringArray()
			var missing := PackedStringArray()
			for other: String in alternative:
				if other == item_id:
					continue
				extras.append(other)
				if _group_count(StringName(other), group) == 0:
					missing.append(ItemCatalog.name_of(StringName(other)).to_lower())
			if missing.is_empty():
				result.effect = Effect.TREAT
				result.injury = kind
				result.extras = extras
				result.reason = ""
				return true
			result.reason = "Falta %s." % " e ".join(missing)
	return false


## Quantos ferimentos do grupo ainda têm tratamento com o que está nas mochilas (a cura da
## cena 10 acaba quando não sobra nenhum). O(p·f·a·i), tudo pequeno.
static func treatable_injuries(group: Array[Survivor]) -> int:
	var count := 0
	for person: Survivor in group:
		if person == null:
			continue
		for kind: Injury.Kind in person.injuries.kinds():
			for option: PackedStringArray in Injury.treatments(kind):
				if _group_has_all(option, group):
					count += 1
					break
	return count


static func _group_has_all(item_ids: PackedStringArray, group: Array[Survivor]) -> bool:
	for item_id: String in item_ids:
		if _group_count(StringName(item_id), group) < 1:
			return false
	return true


static func _no_use_reason(item: ItemData) -> String:
	if item.water_portions > 0 or item.food_portions > 0:
		return "Gasto ao descansar."
	if item.category == ItemData.Category.MEDICINE:
		return "Nenhum ferimento que isso trate."
	return "Não dá para usar."


static func _group_count(item_id: StringName, group: Array[Survivor]) -> int:
	var total := 0
	for survivor: Survivor in group:
		total += survivor.backpack.count_of(item_id)
	return total


# Tira uma unidade do item da mochila de onde saiu o uso; se não houver, da primeira do
# grupo que tiver.
static func _take_from_group(item_id: StringName, source: Backpack, group: Array[Survivor]) -> void:
	if source.remove_item(item_id, 1) == 1:
		return
	for survivor: Survivor in group:
		if survivor.backpack.remove_item(item_id, 1) == 1:
			return


static func _lower(kind: Injury.Kind) -> String:
	return Injury.display_name(kind).to_lower()
