extends TestCase
## CR05, CR09 a CR11: o livro de receitas da cozinha da cena 1. Toda linha da tabela da
## cena dá o resultado previsto, as recusas vêm antes da falta de ferramenta e um arquivo
## errado é recusado com o motivo.

var _book: CraftBook


func before_each() -> void:
	var problems := PackedStringArray()
	_book = CraftBook.load_named("cozinha", problems)
	assert_eq(problems.size(), 0, "o livro da cozinha é lido sem problemas: %s" % str(problems))


func test_stations_of_the_kitchen() -> void:
	assert_eq(_book.station(&"fogao").display_name, "Fogão", "o fogão existe")
	assert_eq(_book.station(&"fogao").tool, &"frigideira", "e pede a frigideira")
	assert_true(_book.station(&"balcao") != null, "o balcão existe")
	assert_false(_book.station(&"balcao").needs_tool(), "e não pede ferramenta")
	assert_true(_book.station(&"forno") == null, "uma estação que não existe não é achada")


func test_every_recipe_of_the_scene() -> void:
	var table := [
		[&"fogao", ["ovo"], &"ovo_frito"],
		[&"fogao", ["manteiga", "ovo"], &"ovo_frito_manteiga"],
		[&"fogao", ["leite", "ovo"], &"ovos_mexidos"],
		[&"fogao", ["manteiga", "leite", "ovo"], &"ovos_mexidos_cremosos"],
		[&"fogao", ["pao"], &"torrada"],
		[&"fogao", ["manteiga", "pao"], &"pao_na_chapa"],
		[&"fogao", ["leite", "ovo", "pao"], &"rabanada"],
		[&"fogao", ["leite"], &"leite_quente"],
		[&"balcao", ["manteiga", "pao"], &"pao_com_manteiga"],
		[&"balcao", ["torrada", "manteiga"], &"torrada_com_manteiga"],
		[&"balcao", ["pao", "ovo_frito"], &"sanduiche_ovo"],
		[&"balcao", ["ovos_mexidos", "torrada"], &"sanduiche_ovo"],
		[&"balcao", ["leite"], &"copo_leite"],
	]
	for row: Array in table:
		var outcome := _book.evaluate(row[0], _items(row[1]), true)
		var what := "%s: %s" % [row[0], " + ".join(PackedStringArray(row[1]))]
		assert_eq(outcome.kind, CraftOutcome.Kind.MADE, "%s faz um item" % what)
		if outcome.result != null:
			assert_eq(outcome.result.id, row[2], "%s faz %s" % [what, row[2]])
		assert_eq(outcome.consumes.size(), (row[1] as Array).size(), "%s gasta cada um" % what)


func test_every_failure_of_the_scene() -> void:
	var table := [
		[&"fogao", ["manteiga"], "Manteiga derretida"],
		[&"fogao", ["manteiga", "leite"], "Leite com manteiga"],
		[&"fogao", ["pao", "leite"], "Pão encharcado"],
		[&"balcao", ["manteiga"], "Comer manteiga pura"],
		[&"balcao", ["leite", "manteiga"], "Leite com manteiga"],
		[&"balcao", ["pao", "leite"], "pão no leite"],
		[&"balcao", ["ovo", "pao"], "Ovo cru"],
		[&"fogao", ["ovo", "pao"], "Acho que isso não vai virar nada"],
	]
	for row: Array in table:
		var outcome := _book.evaluate(row[0], _items(row[1]), true)
		var what := "%s: %s" % [row[0], " + ".join(PackedStringArray(row[1]))]
		assert_eq(outcome.kind, CraftOutcome.Kind.FAILED, "%s não dá certo" % what)
		assert_true(outcome.line.contains(row[2]), "%s tem a fala certa: %s" % [what, outcome.line])


func test_wrong_combinations_can_waste_but_refusals_cannot() -> void:
	assert_true(_book.evaluate(&"fogao", _items(["manteiga"]), true).can_waste, "erro gasta")
	assert_true(_book.evaluate(&"fogao", _items(["ovo", "pao"]), true).can_waste, "o genérico")
	var raw_egg := _book.evaluate(&"balcao", _items(["ovo"]), true)
	assert_false(raw_egg.can_waste, "recusar o ovo cru não gasta o ovo")


func test_coffee_is_refused_before_anything_and_sets_a_flag() -> void:
	var outcome := _book.evaluate(&"fogao", _items(["pote_cafe", "leite"]), false)
	assert_eq(outcome.kind, CraftOutcome.Kind.FAILED, "o café vem antes da falta de frigideira")
	assert_true(outcome.line.contains("café"), "com a fala do café")
	assert_eq(outcome.rule.flag, &"tentou_cafe", "e o marco da história")
	assert_false(outcome.can_waste, "e nada se perde")
	var counter := _book.evaluate(&"balcao", _items(["pote_cafe"]), false)
	assert_eq(counter.rule.id, &"cafe", "no balcão também")


func test_stove_needs_the_pan_but_never_spends_it() -> void:
	var without := _book.evaluate(&"fogao", _items(["ovo"]), false)
	assert_eq(without.kind, CraftOutcome.Kind.NEEDS_TOOL, "sem frigideira não dá")
	assert_eq(without.line, "Preciso da frigideira.", "e o protagonista diz por quê")
	var picked := _book.evaluate(&"fogao", _items(["frigideira", "ovo"]), false)
	assert_eq(picked.kind, CraftOutcome.Kind.MADE, "escolher a frigideira junto também vale")
	assert_eq(picked.consumes.size(), 1, "e ela não é gasta")
	var only_pan := _book.evaluate(&"fogao", _items(["frigideira"]), true)
	assert_eq(only_pan.kind, CraftOutcome.Kind.EMPTY, "só a frigideira é uma mistura vazia")
	var on_counter := _book.evaluate(&"balcao", _items(["frigideira", "pao"]), true)
	assert_eq(on_counter.rule.id, &"frigideira_no_balcao", "no balcão ela é recusada")


func test_empty_and_unknown_stations() -> void:
	var empty := _book.evaluate(&"balcao", [], true)
	assert_eq(empty.kind, CraftOutcome.Kind.EMPTY, "nada escolhido")
	assert_eq(empty.line, "Primeiro escolho o que juntar.", "tem fala própria")
	var unknown := _book.evaluate(&"forno", _items(["ovo"]), true)
	assert_eq(unknown.kind, CraftOutcome.Kind.FAILED, "estação desconhecida não faz nada")
	assert_false(unknown.can_waste, "nem gasta")


func test_tags_stand_for_similar_items() -> void:
	var pan := ItemCatalog.find(&"pao")
	assert_true(CraftRule.token_matches("#pao", pan), "o pão tem a marca de pão")
	assert_true(CraftRule.token_matches("#pao", ItemCatalog.find(&"torrada")), "a torrada também")
	assert_false(CraftRule.token_matches("#pao", ItemCatalog.find(&"ovo")), "o ovo não")
	assert_true(CraftRule.token_matches("pao", pan), "sem marca, vale o id")
	assert_false(CraftRule.token_matches("pao", ItemCatalog.find(&"torrada")), "só ele")


func test_invalid_books_are_refused() -> void:
	var cases := {
		"[]": "objeto",
		'{"id": "x", "stations": {}, "rules": []}': "pelo menos uma estação",
		'{"id": "x", "stations": {"a": {"name": "A", "empty_line": "e"}}, "rules": [], "z": 1}':
		"campo desconhecido",
		_book_with('{"id": "r", "stations": ["b"], "exact": ["ovo"], "line": "x"}'):
		"estação desconhecida",
		_book_with('{"id": "r", "stations": ["a"], "exact": ["ovo_de_pata"], "line": "x"}'):
		"item desconhecido",
		_book_with('{"id": "r", "stations": ["a"], "exact": ["ovo"], "result": "bolo"}'):
		"resultado desconhecido",
		_book_with('{"id": "r", "stations": ["a"], "contains": ["ovo"], "result": "torrada"}'):
		"não faz item",
		_book_with('{"id": "r", "stations": ["a"], "exact": ["ovo"], "contains": ["ovo"]}'):
		"um dos dois",
		_book_with('{"id": "r", "stations": ["a"], "exact": [1], "line": "x"}'): "só aceita textos",
		_book_with('{"id": "r", "stations": ["a"], "exact": ["ovo","ovo","ovo","ovo","ovo"]}'):
		"de 1 a 4",
		_book_with(
			(
				'{"id": "r", "stations": ["a"], "exact": ["ovo"], "line": "x"},'
				+ ' {"id": "r", "stations": ["a"], "exact": ["pao"], "line": "y"}'
			)
		):
		"regra repetida",
	}
	for text: String in cases:
		var problems := PackedStringArray()
		var book := CraftBook.parse(text, problems)
		assert_true(book == null, "recusado: %s" % cases[text])
		assert_true(
			"; ".join(problems).contains(cases[text]),
			"com o motivo '%s': %s" % [cases[text], "; ".join(problems)]
		)
	var bad_name := PackedStringArray()
	assert_true(CraftBook.load_named("../segredo", bad_name) == null, "nome com caminho, não")
	assert_eq(bad_name.size(), 1, "e o motivo é dado")


func _book_with(rule: String) -> String:
	return (
		'{"id": "x", "stations": {"a": {"name": "A", "empty_line": "e"}},'
		+ ' "fallback_line": "f", "rules": [%s]}' % rule
	)


func _items(ids: Array) -> Array[ItemData]:
	var items: Array[ItemData] = []
	for id: Variant in ids:
		var item := ItemCatalog.find(StringName(str(id)))
		assert_true(item != null, "o item %s existe" % id)
		if item != null:
			items.append(item)
	return items
