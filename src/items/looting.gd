class_name Looting
extends RefCounted
## O que os saqueadores da farmácia (cena 9) levam das mochilas do grupo: uma mochila
## inteira, a mais cheia, ou só a água. Funções puras sobre as mochilas, sem cena.


## A ficha de quem tem a mochila com mais espaços ocupados; no empate, a primeira da lista.
## `null` com a lista vazia. O(n · espaços).
static func fullest(survivors: Array[Survivor]) -> Survivor:
	var best: Survivor = null
	var best_used := -1
	for survivor: Survivor in survivors:
		if survivor == null:
			continue
		var used := survivor.backpack.used_slots()
		if used > best_used:
			best = survivor
			best_used = used
	return best


## Esvazia a mochila. Devolve quantas unidades saíram. O(espaços).
static func take_all(backpack: Backpack) -> int:
	if backpack == null:
		return 0
	var taken := 0
	for slot: int in Backpack.SLOTS:
		var stack := backpack.stack_at(slot)
		if stack != null:
			taken += stack.count
	backpack.clear()
	return taken


## Tira a água (garrafas, isotônicos e qualquer item da categoria água) de todas as
## mochilas. Devolve quantas unidades saíram. O(n · espaços).
static func take_water(survivors: Array[Survivor]) -> int:
	var taken := 0
	for survivor: Survivor in survivors:
		if survivor == null:
			continue
		var backpack := survivor.backpack
		for slot: int in Backpack.SLOTS:
			var stack := backpack.stack_at(slot)
			if stack != null and stack.item.category == ItemData.Category.WATER:
				taken += backpack.remove_at(slot, stack.count)
	return taken
