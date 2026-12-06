class_name MenuListView
extends BoxContainer
## Mostra uma `MenuList` na tela: uma `MenuRow` por opção, em coluna ou em linha (as abas).
##
## Passar o cursor do mouse marca a opção; o clique a confirma, como o botão de Confirmar.
## O mouse só vale depois que a lista passou um quadro montada: antes disso as linhas
## ainda estão empilhadas num canto, à espera do arranjo, e um movimento ou clique ali
## cairia na última.

signal activated(id: StringName)

var list: MenuList

var _rows: Array[MenuRow] = []
var _row_width: float
var _mouse_ready: bool = false


func _init(is_vertical: bool = true, row_width: float = 360.0) -> void:
	vertical = is_vertical
	_row_width = row_width
	add_theme_constant_override("separation", 2 if is_vertical else 6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_wait_for_layout()


func _process(_delta: float) -> void:
	_mouse_ready = true
	set_process(false)


## Diz se a lista já aceita o mouse.
func is_mouse_ready() -> bool:
	return _mouse_ready


## Liga a vista a uma lista e monta as linhas. O(n).
func bind(new_list: MenuList) -> void:
	if list != null:
		list.changed.disconnect(_refresh)
	list = new_list
	list.changed.connect(_refresh)
	_refresh()


## Os nomes das opções na tela, na ordem.
func labels() -> PackedStringArray:
	var result := PackedStringArray()
	for row: MenuRow in _rows:
		result.append(row.label_text())
	return result


# Cria ou tira linhas até bater com a lista e atualiza todas. O(n), com n opções.
func _refresh() -> void:
	while _rows.size() > list.size():
		_rows.pop_back().queue_free()
	if _rows.size() < list.size():
		_wait_for_layout()
	while _rows.size() < list.size():
		var row := MenuRow.new(_row_width)
		var index := _rows.size()
		row.hovered.connect(_on_row_hovered.bind(index))
		row.clicked.connect(_on_row_clicked.bind(index))
		add_child(row)
		_rows.append(row)
	for index: int in _rows.size():
		_rows[index].show_item(list.item_at(index), index == list.selected)


# O arranjo das linhas acontece entre este quadro e o próximo `_process`.
func _wait_for_layout() -> void:
	_mouse_ready = false
	set_process(true)


func _on_row_hovered(index: int) -> void:
	if _mouse_ready:
		list.select(index)


func _on_row_clicked(index: int) -> void:
	if not _mouse_ready:
		return
	list.select(index)
	var item := list.item_at(index)
	if item != null and item.enabled:
		activated.emit(item.id)
