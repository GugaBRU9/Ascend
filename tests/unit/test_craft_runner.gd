extends TestCase
## CR05, CR09 e CR10: uma tentativa de crafting aplicada às mochilas do grupo. A receita
## gasta os ingredientes e nunca a ferramenta; o item feito vai para a primeira mochila
## com espaço; o erro só gasta fora do tutorial; a descoberta entra no catálogo uma vez.

var _book: CraftBook
var _you: Survivor
var _caio: Survivor
var _state: StoryState


func before_each() -> void:
	_book = CraftBook.load_named("cozinha")
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_state = StoryState.new()


func test_a_recipe_spends_ingredients_and_keeps_the_pan() -> void:
	_you.backpack.add(_item(&"ovo"), 2)
	_you.backpack.add(_item(&"leite"))
	_caio.backpack.add(_item(&"frigideira"))
	var outcome := _craft(&"fogao", true, [&"ovo", &"leite"])
	assert_true(outcome.is_made(), "a frigideira na mochila do Caio vale")
	assert_eq(outcome.result.id, &"ovos_mexidos", "sai ovos mexidos")
	assert_eq(_you.backpack.count_of(&"ovo"), 1, "um ovo foi gasto")
	assert_eq(_you.backpack.count_of(&"leite"), 0, "o leite também")
	assert_eq(_caio.backpack.count_of(&"frigideira"), 1, "a frigideira fica")
	assert_eq(_you.backpack.count_of(&"ovos_mexidos"), 1, "o prato vai para o protagonista")


func test_the_first_time_goes_to_the_catalog() -> void:
	_you.backpack.add(_item(&"ovo"), 2)
	_you.backpack.add(_item(&"frigideira"))
	var first := _craft(&"fogao", true, [&"ovo"])
	assert_true(first.discovered, "a primeira vez é uma descoberta")
	assert_eq(first.catalog_text, "Fogão: Ovo → Ovo frito", "com a estação e os ingredientes")
	assert_true(_state.has_discovery(&"ovo_frito"), "e fica no catálogo")
	var second := _craft(&"fogao", true, [&"ovo"])
	assert_true(second.is_made(), "dá para repetir")
	assert_false(second.discovered, "mas não é descoberta de novo")
	assert_eq(_state.discoveries().size(), 1, "o catálogo não repete")


func test_without_space_nothing_is_spent() -> void:
	_you.backpack.add(_item(&"frigideira"))
	# Dois ovos: gastar um não abre espaço.
	_you.backpack.add(_item(&"ovo"), 2)
	# Enche os espaços livres com itens que ocupam um espaço cada.
	for slot: int in Backpack.SLOTS - 2:
		_you.backpack.add(_item(&"pote_cafe"))
	for slot: int in Backpack.SLOTS:
		_caio.backpack.add(_item(&"frigideira"))
	var outcome := _craft(&"fogao", true, [&"ovo"])
	assert_false(outcome.is_made(), "não dá certo sem espaço")
	assert_eq(outcome.line, CraftRunner.NO_SPACE_LINE, "e o protagonista diz por quê")
	assert_eq(_you.backpack.count_of(&"ovo"), 2, "o ovo volta")
	assert_false(_state.has_discovery(&"ovo_frito"), "e nada entra no catálogo")


func test_the_dish_goes_to_another_backpack_when_full() -> void:
	_you.backpack.add(_item(&"frigideira"))
	_you.backpack.add(_item(&"ovo"), 2)
	for slot: int in Backpack.SLOTS - 2:
		_you.backpack.add(_item(&"pote_cafe"))
	var outcome := _craft(&"fogao", true, [&"ovo"])
	assert_true(outcome.is_made(), "com espaço no grupo, dá certo")
	assert_eq(_caio.backpack.count_of(&"ovo_frito"), 1, "o prato vai para o Caio")


func test_wrong_combination_is_free_in_the_tutorial() -> void:
	_you.backpack.add(_item(&"manteiga"))
	_you.backpack.add(_item(&"frigideira"))
	var outcome := _craft(&"fogao", true, [&"manteiga"])
	assert_eq(outcome.kind, CraftOutcome.Kind.FAILED, "não dá certo")
	assert_false(outcome.wasted, "mas no tutorial nada se perde")
	assert_eq(_you.backpack.count_of(&"manteiga"), 1, "a manteiga fica")


func test_wrong_combination_wastes_outside_the_tutorial() -> void:
	_you.backpack.add(_item(&"manteiga"))
	_you.backpack.add(_item(&"frigideira"))
	var outcome := _craft(&"fogao", false, [&"manteiga", &"frigideira"])
	assert_true(outcome.wasted, "fora do tutorial, o erro gasta")
	assert_eq(_you.backpack.count_of(&"manteiga"), 0, "a manteiga se perdeu")
	assert_eq(_you.backpack.count_of(&"frigideira"), 1, "a frigideira, nunca")


func test_refusals_never_waste_and_set_their_flag() -> void:
	_you.backpack.add(_item(&"pote_cafe"))
	var outcome := _craft(&"balcao", false, [&"pote_cafe"])
	assert_false(outcome.wasted, "a recusa do café não gasta nada")
	assert_eq(_you.backpack.count_of(&"pote_cafe"), 1, "o pote fica")
	assert_true(_state.has_flag(&"tentou_cafe"), "e a história lembra")


func test_items_not_in_the_group_are_refused() -> void:
	var outcome := _craft(&"balcao", false, [&"leite"])
	assert_false(outcome.is_made(), "não dá para usar o que ninguém carrega")
	assert_eq(outcome.line, "Não tenho mais leite.", "e o protagonista diz o que falta")


func test_a_tool_left_on_the_station_counts() -> void:
	_you.backpack.add(_item(&"ovo"))
	var selection: Array[ItemData] = [_item(&"ovo")]
	var group: Array[Survivor] = [_you, _caio]
	var without := CraftRunner.craft(_book, &"fogao", true, selection, group, _state)
	assert_eq(without.kind, CraftOutcome.Kind.NEEDS_TOOL, "sem frigideira no grupo, falta ela")
	var at_home := CraftRunner.craft(_book, &"fogao", true, selection, group, _state, true)
	assert_true(at_home.is_made(), "a frigideira em cima do fogão de casa vale")
	assert_eq(_you.backpack.count_of(&"ovo_frito"), 1, "e o ovo frito sai")


func _craft(station: StringName, tutorial: bool, ids: Array) -> CraftOutcome:
	var selection: Array[ItemData] = []
	for id: Variant in ids:
		selection.append(_item(id as StringName))
	var group: Array[Survivor] = [_you, _caio]
	return CraftRunner.craft(_book, station, tutorial, selection, group, _state)


func _item(id: StringName) -> ItemData:
	return ItemCatalog.find(id)
