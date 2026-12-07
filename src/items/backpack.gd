class_name Backpack
extends RefCounted
## A mochila de uma pessoa do grupo (SB06): 12 espaços, e itens iguais empilham até 5 por
## espaço.
##
## Regra pura. Um item que guarda quanta água ainda tem (panela, balde) ocupa um espaço
## só para ele. A arma e o equipamento vestidos não passam por aqui.

signal changed

const SLOTS: int = 12

var _slots: Array[ItemStack] = []


func _init() -> void:
	_slots.resize(SLOTS)


## O que há no espaço `slot`, ou `null` se está vazio ou não existe.
func stack_at(slot: int) -> ItemStack:
	return _slots[slot] if slot >= 0 and slot < SLOTS else null


func used_slots() -> int:
	var used := 0
	for stack: ItemStack in _slots:
		if stack != null:
			used += 1
	return used


func is_empty() -> bool:
	return used_slots() == 0


## Quantas unidades do item `item_id` há na mochila. O(n), com n = 12.
func count_of(item_id: StringName) -> int:
	var total := 0
	for stack: ItemStack in _slots:
		if stack != null and stack.item.id == item_id:
			total += stack.count
	return total


## O primeiro espaço com o item `item_id`, ou -1.
func slot_of(item_id: StringName) -> int:
	for slot: int in SLOTS:
		if _slots[slot] != null and _slots[slot].item.id == item_id:
			return slot
	return -1


## Quantas unidades de `item` ainda cabem. O(n).
func space_for(item: ItemData) -> int:
	var space := 0
	for stack: ItemStack in _slots:
		if stack == null:
			space += item.max_stack
		elif stack.item.id == item.id and not item.tracks_water():
			space += item.max_stack - stack.count
	return space


## Guarda até `count` unidades: primeiro completa as pilhas que já existem, depois ocupa
## espaços vazios. `water` é a água de um recipiente que não está cheio (-1: cheio).
## Devolve quantas unidades entraram. O(n).
func add(item: ItemData, count: int = 1, water: int = -1) -> int:
	if item == null or count <= 0:
		return 0
	var left := count
	if not item.tracks_water():
		for stack: ItemStack in _slots:
			if left > 0 and stack != null and stack.item.id == item.id:
				var moved := mini(left, item.max_stack - stack.count)
				stack.count += moved
				left -= moved
	for slot: int in SLOTS:
		if left <= 0:
			break
		if _slots[slot] == null:
			var moved := mini(left, item.max_stack)
			_slots[slot] = ItemStack.new(item, moved, water)
			left -= moved
	if left < count:
		changed.emit()
	return count - left


## Copia a mochila para uma lista de 12 entradas de tipos simples, para o salvamento.
## Espaço vazio vira `null`; um recipiente guarda também a água que resta.
func to_list() -> Array:
	var result: Array = []
	for stack: ItemStack in _slots:
		if stack == null:
			result.append(null)
			continue
		var entry := {"item": String(stack.item.id), "count": stack.count}
		if stack.item.tracks_water():
			entry["water"] = stack.water_left
		result.append(entry)
	return result


## Troca o conteúdo pelo de uma lista salva, espaço por espaço. Item desconhecido,
## quantidade fora da faixa ou espaço a mais ficam de fora e vão para `problems`. O(n).
func restore(data: Variant, problems: PackedStringArray) -> void:
	for slot: int in SLOTS:
		_slots[slot] = null
	if not data is Array:
		problems.append("mochila não é uma lista")
	else:
		var entries := data as Array
		if entries.size() > SLOTS:
			problems.append("espaços a mais na mochila ignorados")
		for slot: int in mini(entries.size(), SLOTS):
			_slots[slot] = _stack_from(entries[slot], problems)
	changed.emit()


## Tira até `count` unidades do espaço `slot`. Devolve quantas saíram.
func remove_at(slot: int, count: int = 1) -> int:
	var stack := stack_at(slot)
	if stack == null or count <= 0:
		return 0
	var removed := mini(count, stack.count)
	stack.count -= removed
	if stack.count <= 0:
		_slots[slot] = null
	changed.emit()
	return removed


## Tira até `count` unidades do item `item_id`, de onde houver. Devolve quantas saíram.
func remove_item(item_id: StringName, count: int = 1) -> int:
	var left := count
	for slot: int in SLOTS:
		if left <= 0:
			break
		if _slots[slot] != null and _slots[slot].item.id == item_id:
			left -= remove_at(slot, left)
	return count - left


## Passa o que há no espaço `slot` para outra mochila, até onde couber. Devolve quantas
## unidades passaram.
func give(slot: int, other: Backpack) -> int:
	var stack := stack_at(slot)
	if stack == null or other == null or other == self:
		return 0
	var moved := other.add(stack.item, stack.count, stack.water_left)
	return remove_at(slot, moved)


func clear() -> void:
	if is_empty():
		return
	_slots.fill(null)
	changed.emit()


## Porções de água na mochila (SB09). O(n).
func water() -> int:
	var total := 0
	for stack: ItemStack in _slots:
		if stack != null:
			total += stack.water()
	return total


## Porções de comida na mochila. O(n).
func food() -> int:
	var total := 0
	for stack: ItemStack in _slots:
		if stack != null:
			total += stack.food()
	return total


## Gasta até `portions` porções de água. Um recipiente fica na mochila, vazio; uma
## garrafa some. Devolve quantas porções saíram. O(n).
func take_water(portions: int) -> int:
	var left := portions
	for slot: int in SLOTS:
		var stack := _slots[slot]
		if left <= 0:
			break
		if stack == null or stack.water() <= 0:
			continue
		if stack.item.tracks_water():
			var used := mini(left, stack.water_left)
			stack.water_left -= used
			left -= used
			if stack.water_left <= 0 and not stack.item.refillable:
				_slots[slot] = null
		else:
			var units := mini(ceili(float(left) / stack.item.water_portions), stack.count)
			left -= units * stack.item.water_portions
			stack.count -= units
			if stack.count <= 0:
				_slots[slot] = null
	if left < portions:
		changed.emit()
	return portions - maxi(left, 0)


## Gasta até `portions` porções de comida. Devolve quantas saíram. O(n).
func take_food(portions: int) -> int:
	var left := portions
	for slot: int in SLOTS:
		var stack := _slots[slot]
		if left <= 0:
			break
		if stack == null or stack.food() <= 0:
			continue
		var units := mini(ceili(float(left) / stack.item.food_portions), stack.count)
		left -= units * stack.item.food_portions
		stack.count -= units
		if stack.count <= 0:
			_slots[slot] = null
	if left < portions:
		changed.emit()
	return portions - maxi(left, 0)


## Enche os recipientes da mochila, com no máximo `limit` porções (negativo: sem limite).
## Devolve quantas porções entraram. O(n).
func refill(limit: int = -1) -> int:
	var added := 0
	for stack: ItemStack in _slots:
		if stack == null or not stack.item.refillable:
			continue
		var room := stack.item.water_portions - stack.water_left
		if limit >= 0:
			room = mini(room, limit - added)
		if room <= 0:
			continue
		added += room
		stack.water_left += room
	if added > 0:
		changed.emit()
	return added


# Uma pilha salva, conferida contra o catálogo, ou `null`.
static func _stack_from(entry: Variant, problems: PackedStringArray) -> ItemStack:
	if entry == null:
		return null
	var record := entry as Dictionary if entry is Dictionary else {}
	var item_id := JsonValues.text(record.get("item"), 64)
	var item := ItemCatalog.find(StringName(item_id)) if not item_id.is_empty() else null
	var count := JsonValues.whole(record.get("count"), 0)
	if item == null or count < 1 or count > item.max_stack:
		problems.append("pilha inválida na mochila ignorada ('%s')" % item_id)
		return null
	var water := -1
	if item.tracks_water():
		water = JsonValues.whole(record.get("water"), -1)
		if water < 0 or water > item.water_portions:
			problems.append("água inválida em %s; fica vazio" % item.display_name)
			water = 0
	return ItemStack.new(item, count, water)
