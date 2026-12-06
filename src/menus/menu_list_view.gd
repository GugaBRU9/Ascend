class_name MenuListView
extends BoxContainer
## Mostra uma `MenuList` na tela: uma `MenuRow` por opção, em coluna ou em linha (as abas).
##
## Passar o cursor do mouse marca a opção; o clique a confirma, como o botão de Confirmar.

signal activated(id: StringName)

var list: MenuList

var _rows: Array[MenuRow] = []
var _row_width: float


func _init(is_vertical: bool = true, row_width: float = 360.0) -> void:
	vertical = is_vertical
	_row_width = row_width
	add_theme_constant_override("separation", 2 if is_vertical else 6)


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
	while _rows.size() < list.size():
		var row := MenuRow.new(_row_width)
		var index := _rows.size()
		row.hovered.connect(_on_row_hovered.bind(index))
		row.clicked.connect(_on_row_clicked.bind(index))
		add_child(row)
		_rows.append(row)
	for index: int in _rows.size():
		_rows[index].show_item(list.item_at(index), index == list.selected)


func _on_row_hovered(index: int) -> void:
	list.select(index)


func _on_row_clicked(index: int) -> void:
	list.select(index)
	var item := list.item_at(index)
	if item != null and item.enabled:
		activated.emit(item.id)
