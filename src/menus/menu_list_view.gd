class_name MenuListView
extends BoxContainer
## Mostra uma `MenuList` na tela: uma `MenuRow` por opção, em coluna ou em linha (as abas).
##
## Passar o cursor do mouse marca a opção; o clique a confirma, como o botão de Confirmar.
## O botão de lado de uma opção (a lixeira de um save) se marca e se clica do mesmo jeito,
## e avisa por `side_activated`.
## O mouse só vale depois que a lista passou um quadro montada: antes disso as linhas
## ainda estão empilhadas num canto, à espera do arranjo, e um movimento ou clique ali
## cairia na última.

signal activated(id: StringName)
## O botão de lado da opção `id` foi clicado.
signal side_activated(id: StringName)

var list: MenuList

var _rows: Array[MenuRow] = []
var _row_width: float
var _gate: LayoutGate = LayoutGate.new()


func _init(is_vertical: bool = true, row_width: float = 360.0) -> void:
	vertical = is_vertical
	_row_width = row_width
	add_theme_constant_override("separation", 2 if is_vertical else 6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_gate.close()


## Diz se a lista já aceita o mouse.
func is_mouse_ready() -> bool:
	return _gate.is_open()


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
		_gate.close()
	while _rows.size() < list.size():
		var row := MenuRow.new(_row_width)
		var index := _rows.size()
		row.hovered.connect(_on_row_hovered.bind(index))
		row.clicked.connect(_on_row_clicked.bind(index))
		add_child(row)
		_rows.append(row)
	var reserve_side := false
	for index: int in list.size():
		reserve_side = reserve_side or list.item_at(index).side_icon != &""
	for index: int in _rows.size():
		var selected := index == list.selected
		_rows[index].show_item(list.item_at(index), selected, list.on_side, reserve_side)


## A linha de posição `index`, para os testes e as capturas.
func row_at(index: int) -> MenuRow:
	return _rows[index] if index >= 0 and index < _rows.size() else null


func _on_row_hovered(side: bool, index: int) -> void:
	if _gate.is_open():
		list.select(index)
		list.focus_side(side)


func _on_row_clicked(side: bool, index: int) -> void:
	if not _gate.is_open():
		return
	list.select(index)
	list.focus_side(side)
	var item := list.item_at(index)
	if item == null or not item.enabled:
		return
	if side and item.side_icon != &"":
		side_activated.emit(item.id)
	else:
		activated.emit(item.id)
