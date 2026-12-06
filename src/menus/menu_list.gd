class_name MenuList
extends RefCounted
## Lista de opções de um menu: quais são, qual está marcada e quais estão desligadas.
##
## Não desenha nada; a `MenuListView` mostra. Uma opção desligada aparece apagada e é
## pulada ao andar pela lista.

signal changed


## Uma opção: nome curto e ícone (UX04) e, nas opções com valor, o valor atual.
class Item:
	extends RefCounted
	var id: StringName
	var label: String
	var icon: StringName
	var enabled: bool = true
	var value: String = ""


var selected: int = -1

var _items: Array[Item] = []


## Acrescenta uma opção ao fim da lista. A primeira opção ligada já fica marcada.
func add(id: StringName, label: String, icon: StringName = &"", enabled: bool = true) -> void:
	var item := Item.new()
	item.id = id
	item.label = label
	item.icon = icon
	item.enabled = enabled
	_items.append(item)
	if selected < 0 and enabled:
		selected = _items.size() - 1
	changed.emit()


## Tira todas as opções.
func clear() -> void:
	_items.clear()
	selected = -1
	changed.emit()


func size() -> int:
	return _items.size()


func item_at(index: int) -> Item:
	return _items[index] if index >= 0 and index < _items.size() else null


## Identificador da opção marcada, ou vazio se não há nenhuma.
func selected_id() -> StringName:
	var item := item_at(selected)
	return item.id if item != null else &""


## Anda `step` opções para baixo (ou para cima, se negativo), pulando as desligadas e
## dando a volta. Devolve se a marca mudou. O(n).
func move(step: int) -> bool:
	if _items.is_empty() or step == 0:
		return false
	var direction := signi(step)
	var index := selected
	for _try: int in _items.size():
		index = posmod(index + direction, _items.size())
		if _items[index].enabled:
			return select(index)
	return false


## Marca a opção de posição `index`, se ela existe e está ligada.
func select(index: int) -> bool:
	var item := item_at(index)
	if item == null or not item.enabled or index == selected:
		return false
	selected = index
	changed.emit()
	return true


## Marca a primeira opção ligada.
func select_first() -> void:
	selected = -1
	for index: int in _items.size():
		if _items[index].enabled:
			selected = index
			break
	changed.emit()


func select_id(id: StringName) -> bool:
	return select(_index_of(id))


func set_enabled(id: StringName, enabled: bool) -> void:
	var item := item_at(_index_of(id))
	if item == null or item.enabled == enabled:
		return
	item.enabled = enabled
	if not enabled and item_at(selected) == item:
		select_first()
		return
	changed.emit()


## Troca o valor mostrado ao lado da opção.
func set_value(id: StringName, value: String) -> void:
	var item := item_at(_index_of(id))
	if item == null or item.value == value:
		return
	item.value = value
	changed.emit()


func value_of(id: StringName) -> String:
	var item := item_at(_index_of(id))
	return item.value if item != null else ""


func _index_of(id: StringName) -> int:
	for index: int in _items.size():
		if _items[index].id == id:
			return index
	return -1
