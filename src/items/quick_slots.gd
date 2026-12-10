class_name QuickSlots
extends RefCounted
## Os 4 atalhos de item rápido do protagonista (UI09): cada um guarda o `id` de um item.
##
## Regra pura. O atalho aponta para o tipo de item, não para um espaço da mochila: ele
## continua valendo quando a pilha acaba e volta a funcionar quando o item é pego de novo.
## Um item fica em no máximo um atalho.

signal changed

const COUNT: int = 4
const NONE: int = -1

var _ids: Array[StringName] = [&"", &"", &"", &""]


## O item do atalho `slot` (0 a 3), ou vazio.
func id_at(slot: int) -> StringName:
	return _ids[slot] if slot >= 0 and slot < COUNT else &""


## O atalho em que o item está, ou `NONE`.
func slot_of(item_id: StringName) -> int:
	return _ids.find(item_id) if item_id != &"" else NONE


func is_empty() -> bool:
	for id: StringName in _ids:
		if id != &"":
			return false
	return true


## Põe o item no atalho `slot`, tirando-o de outro atalho em que estivesse. Devolve falso
## se o atalho não existe ou o `id` é vazio.
func assign(slot: int, item_id: StringName) -> bool:
	if slot < 0 or slot >= COUNT or item_id == &"":
		return false
	if _ids[slot] == item_id:
		return true
	var previous := slot_of(item_id)
	if previous != NONE:
		_ids[previous] = &""
	_ids[slot] = item_id
	changed.emit()
	return true


## Tira o item do atalho em que ele está. Devolve falso se não estava em nenhum.
func unassign(item_id: StringName) -> bool:
	var slot := slot_of(item_id)
	if slot == NONE:
		return false
	_ids[slot] = &""
	changed.emit()
	return true


## Passa o item para o próximo atalho livre (`step` 1) ou para o anterior (-1), na ordem
## nenhum, 1, 2, 3, 4, nenhum. Atalhos ocupados por outro item são pulados. Devolve o
## atalho em que ele ficou, ou `NONE`. O(1).
func cycle(item_id: StringName, step: int) -> int:
	if item_id == &"" or step == 0:
		return slot_of(item_id)
	var direction := signi(step)
	var slot := slot_of(item_id)
	for _try: int in COUNT:
		slot += direction
		if slot < 0 or slot >= COUNT:
			break
		if _ids[slot] == &"":
			assign(slot, item_id)
			return slot
	unassign(item_id)
	return NONE


## Os 4 atalhos como textos, para o salvamento. Atalho vazio vira "".
func to_list() -> Array[String]:
	var ids: Array[String] = []
	for id: StringName in _ids:
		ids.append(String(id))
	return ids


## Troca os atalhos pelos de uma lista salva. Item desconhecido ou repetido fica vazio e
## vai para `problems`.
func restore(data: Variant, problems: PackedStringArray) -> void:
	for slot: int in COUNT:
		_ids[slot] = &""
	var entries := data as Array if data is Array else []
	if not data is Array or entries.size() > COUNT:
		problems.append("atalhos inválidos")
	for slot: int in mini(entries.size(), COUNT):
		var id := StringName(JsonValues.text(entries[slot], 64))
		if id == &"":
			continue
		if ItemCatalog.find(id) == null or _ids.has(id):
			problems.append("atalho %d inválido" % (slot + 1))
		else:
			_ids[slot] = id
	changed.emit()
