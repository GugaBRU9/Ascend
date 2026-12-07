class_name RestRule
extends RefCounted
## Água e comida do grupo e o descanso (SB04, SB08 e SB09).
##
## Regra pura. Não há barra de fome nem de sede: cada descanso gasta 1 porção de água e 1
## de comida por pessoa do grupo. Sem o bastante para todos, nada é gasto e a vida não
## volta. Os ferimentos continuam: só o item certo os trata (SB05).


## O que um descanso fez.
class Result:
	extends RefCounted
	## Verdadeiro se havia água e comida para todos.
	var supplied: bool = false
	var water_used: int = 0
	var food_used: int = 0
	## Vida recuperada, somada entre todos.
	var healed: float = 0.0
	## Quantas porções faltaram para o descanso valer.
	var water_missing: int = 0
	var food_missing: int = 0


## Porções de água em todas as mochilas do grupo. O(g·n), com g pessoas e n espaços.
static func water(group: Array[Survivor]) -> int:
	var total := 0
	for survivor: Survivor in group:
		total += survivor.backpack.water()
	return total


## Porções de comida em todas as mochilas do grupo. O(g·n).
static func food(group: Array[Survivor]) -> int:
	var total := 0
	for survivor: Survivor in group:
		total += survivor.backpack.food()
	return total


## Enche os recipientes de todas as mochilas (SB09), com no máximo `limit` porções
## (negativo: sem limite). Devolve quantas porções entraram.
static func refill(group: Array[Survivor], limit: int = -1) -> int:
	var added := 0
	for survivor: Survivor in group:
		var left := -1 if limit < 0 else limit - added
		if left == 0:
			break
		added += survivor.backpack.refill(left)
	return added


## Se alguém de pé tem vida para recuperar. Sem ninguém assim, descansar não mudaria
## nada; quem caiu não conta, porque o descanso não o levanta. O(g).
static func anyone_hurt(group: Array[Survivor]) -> bool:
	for survivor: Survivor in group:
		if not survivor.is_down() and survivor.health.current < survivor.health.max_health():
			return true
	return false


## Faz o grupo descansar. Com água e comida para todos, gasta uma porção de cada por
## pessoa e devolve a vida de quem está de pé; quem caiu precisa ser levantado antes.
static func rest(group: Array[Survivor]) -> Result:
	var result := Result.new()
	var needed := group.size()
	result.water_missing = maxi(needed - water(group), 0)
	result.food_missing = maxi(needed - food(group), 0)
	if result.water_missing > 0 or result.food_missing > 0:
		return result
	result.supplied = true
	result.water_used = _take(group, needed, true)
	result.food_used = _take(group, needed, false)
	for survivor: Survivor in group:
		if survivor.is_down():
			continue
		result.healed += survivor.health.max_health() - survivor.health.current
		survivor.health.restore_full()
	return result


## Uma frase curta com o que o descanso fez, para o aviso na tela.
static func summary(result: Result) -> String:
	if result.supplied:
		return "Descanso: -%d água, -%d comida" % [result.water_used, result.food_used]
	return "Sem descanso: falta %s" % missing_text(result)


## O que faltou para o descanso valer: "1 de água e 2 de comida".
static func missing_text(result: Result) -> String:
	var missing := PackedStringArray()
	if result.water_missing > 0:
		missing.append("%d de água" % result.water_missing)
	if result.food_missing > 0:
		missing.append("%d de comida" % result.food_missing)
	return " e ".join(missing)


static func _take(group: Array[Survivor], portions: int, is_water: bool) -> int:
	var left := portions
	for survivor: Survivor in group:
		if left <= 0:
			break
		if is_water:
			left -= survivor.backpack.take_water(left)
		else:
			left -= survivor.backpack.take_food(left)
	return portions - left
