extends TestCase
## UX04 e UX06: as listas dos menus marcam uma opção por vez e pulam as desligadas.

var _list: MenuList
var _changes: Array[int]


func before_each() -> void:
	_list = MenuList.new()
	_list.add(&"a", "Continuar", MenuIcons.CONTINUE, false)
	_list.add(&"b", "Novo jogo", MenuIcons.NEW_GAME)
	_list.add(&"c", "Carregar", MenuIcons.LOAD, false)
	_list.add(&"d", "Opções", MenuIcons.OPTIONS)
	_list.add(&"e", "Sair", MenuIcons.QUIT)
	_changes = [0]
	_list.changed.connect(_on_changed)


func test_first_enabled_item_starts_selected() -> void:
	assert_eq(_list.size(), 5, "a lista guarda todas as opções")
	assert_eq(_list.selected_id(), &"b", "a marca começa na primeira opção ligada")
	assert_eq(_list.item_at(0).label, "Continuar", "cada opção tem nome")
	assert_eq(_list.item_at(0).icon, MenuIcons.CONTINUE, "e ícone (UX04)")
	assert_true(_list.item_at(9) == null, "fora da lista não há opção")


func test_moving_skips_disabled_items_and_wraps() -> void:
	assert_true(_list.move(1), "descer muda a marca")
	assert_eq(_list.selected_id(), &"d", "pulando a opção desligada")
	_list.move(1)
	assert_eq(_list.selected_id(), &"e", "até a última")
	_list.move(1)
	assert_eq(_list.selected_id(), &"b", "e dá a volta, pulando a primeira, desligada")
	_list.move(-1)
	assert_eq(_list.selected_id(), &"e", "subir também dá a volta")
	assert_false(_list.move(0), "passo zero não muda nada")
	assert_eq(_changes[0], 4, "cada mudança de marca é avisada uma vez")


func test_disabled_items_cannot_be_selected() -> void:
	assert_false(_list.select(0), "uma opção desligada não pode ser marcada")
	assert_false(_list.select_id(&"c"), "nem pelo nome")
	assert_false(_list.select(42), "nem uma que não existe")
	assert_true(_list.select_id(&"e"), "uma ligada pode")
	assert_false(_list.select_id(&"e"), "marcar a mesma de novo não é mudança")


func test_disabling_the_selected_item_moves_the_mark() -> void:
	_list.set_enabled(&"b", false)
	assert_eq(_list.selected_id(), &"d", "a marca vai para a primeira opção ainda ligada")
	_list.set_enabled(&"a", true)
	_list.select_first()
	assert_eq(_list.selected_id(), &"a", "uma opção religada volta a valer")


func test_values_and_a_list_with_nothing_enabled() -> void:
	_list.set_value(&"d", "1280 x 720")
	assert_eq(_list.value_of(&"d"), "1280 x 720", "uma opção pode mostrar um valor")
	assert_eq(_list.value_of(&"nao_existe"), "", "uma opção que não existe não tem valor")
	var empty := MenuList.new()
	assert_eq(empty.selected_id(), &"", "lista vazia não tem marca")
	assert_false(empty.move(1), "nem para onde andar")
	empty.add(&"x", "Desligada", &"", false)
	assert_eq(empty.selected_id(), &"", "com tudo desligado, nada fica marcado")
	assert_false(empty.move(1), "e andar não marca nada")


func test_every_icon_name_is_known() -> void:
	var names := MenuIcons.names()
	for index: int in _list.size():
		assert_true(names.has(_list.item_at(index).icon), "o ícone de cada opção existe")
	for index: int in CharacterMenu.TAB_ICONS.size():
		assert_true(names.has(CharacterMenu.TAB_ICONS[index]), "e o de cada aba também")


func test_the_side_button_follows_the_selection() -> void:
	var list := MenuList.new()
	list.add(&"a", "Com lixeira")
	list.add(&"b", "Sem lixeira")
	list.add(&"c", "Com lixeira")
	list.set_side_icon(&"a", MenuIcons.ERASE)
	list.set_side_icon(&"c", MenuIcons.ERASE)
	assert_true(list.focus_side(true), "a marca vai para o botão de lado")
	assert_false(list.focus_side(true), "e não muda se já está lá")
	list.move(1)
	assert_false(list.on_side, "numa opção sem botão de lado, a marca sai dele")
	assert_false(list.focus_side(true), "e não tem como ir para ele")
	list.move(1)
	assert_true(list.focus_side(true), "na próxima com botão, volta a poder")
	list.set_side_icon(&"c", &"")
	assert_false(list.on_side, "tirar o botão da opção marcada tira a marca dele")
	assert_false(list.focus_side(false), "e voltar para a opção não muda nada")
	list.focus_side(true)
	list.clear()
	assert_false(list.on_side, "limpar a lista também")


# Ligado a um método, e não a uma lambda: a lambda prenderia este teste no objeto que ele
# guarda (um ciclo de referências que só some quando o jogo fecha).
func _on_changed() -> void:
	_changes[0] += 1
