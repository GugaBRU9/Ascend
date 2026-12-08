extends TestCase
## RF14.4, RF02.1 e CP05: a história guarda os marcos, as escolhas e a confiança.

var _state: StoryState


func before_each() -> void:
	_state = StoryState.new()


func test_flags_are_set_and_cleared() -> void:
	assert_false(_state.has_flag(&"professor_resgatado"), "começa sem marcos")
	_state.set_flag(&"professor_resgatado")
	assert_true(_state.has_flag(&"professor_resgatado"), "o marco fica guardado")
	_state.clear_flag(&"professor_resgatado")
	assert_false(_state.has_flag(&"professor_resgatado"), "e pode ser desligado")


func test_trust_is_clamped() -> void:
	assert_eq(_state.trust_of(&"caio"), 0, "a confiança começa em zero")
	_state.add_trust(&"caio", 3)
	assert_eq(_state.trust_of(&"caio"), 3, "soma")
	_state.add_trust(&"caio", 10)
	assert_eq(_state.trust_of(&"caio"), 5, "não passa de 5")
	_state.add_trust(&"caio", -30)
	assert_eq(_state.trust_of(&"caio"), -5, "nem fica abaixo de -5")
	assert_eq(_state.trust_of(&"lia"), 0, "a de cada companheiro é separada")


func test_trust_levels() -> void:
	assert_eq(_state.trust_level(&"lia"), StoryState.TrustLevel.NEUTRAL, "em zero, neutra")
	_state.add_trust(&"lia", 1)
	assert_eq(_state.trust_level(&"lia"), StoryState.TrustLevel.NEUTRAL, "em 1, ainda neutra")
	_state.add_trust(&"lia", 1)
	assert_eq(_state.trust_level(&"lia"), StoryState.TrustLevel.HIGH, "a partir de 2, alta")
	_state.add_trust(&"lia", -3)
	assert_eq(_state.trust_level(&"lia"), StoryState.TrustLevel.NEUTRAL, "em -1, neutra")
	_state.add_trust(&"lia", -1)
	assert_eq(_state.trust_level(&"lia"), StoryState.TrustLevel.LOW, "até -2, baixa")


func test_choices_are_recorded_in_order() -> void:
	assert_false(_state.chose(&"cena_1", &"lutar"), "começa sem escolhas")
	_state.record_choice(&"cena_1", &"lutar")
	_state.record_choice(&"cena_3", &"direto")
	assert_eq(_state.choice_count(), 2, "as duas ficam guardadas")
	assert_true(_state.chose(&"cena_1", &"lutar"), "a primeira foi feita")
	assert_true(_state.chose(&"cena_3", &"direto"), "a segunda também")
	assert_false(_state.chose(&"cena_1", &"esperar"), "a outra opção da cena não")
	assert_false(_state.chose(&"cena_3", &"lutar"), "nem a mesma opção em outra cena")
	var saved: Array = _state.to_dict()["choices"]
	assert_eq(saved[0]["dialogue"], "cena_1", "na ordem em que foram feitas")
	assert_eq(saved[1]["choice"], "direto", "com o nome da opção")


func test_changed_fires_only_when_something_changes() -> void:
	var count: Array[int] = [0]
	_state.changed.connect(func() -> void: count[0] += 1)
	_state.set_flag(&"a")
	_state.set_flag(&"a")
	assert_eq(count[0], 1, "ligar um marco já ligado não avisa de novo")
	_state.clear_flag(&"nao_existe")
	assert_eq(count[0], 1, "desligar um marco que não existe não avisa")
	_state.add_trust(&"caio", 5)
	_state.add_trust(&"caio", 1)
	assert_eq(count[0], 2, "confiança no limite não muda nem avisa")
	_state.record_choice(&"cena", &"opcao")
	assert_eq(count[0], 3, "uma escolha avisa")


func test_survives_a_trip_through_json() -> void:
	_state.set_flag(&"cruzamento_atravessado")
	_state.set_flag(&"alarme_ligado")
	_state.add_trust(&"caio", 2)
	_state.add_trust(&"lia", -3)
	_state.record_choice(&"cena_7", &"levar_a_mochila")
	var text := JSON.stringify(_state.to_dict())
	var problems := PackedStringArray()
	var loaded := StoryState.from_dict(JSON.parse_string(text) as Dictionary, problems)
	assert_eq(problems.size(), 0, "nada é recusado ao ler de volta")
	assert_true(loaded.has_flag(&"cruzamento_atravessado"), "um marco volta")
	assert_true(loaded.has_flag(&"alarme_ligado"), "o outro também")
	assert_eq(loaded.trust_of(&"caio"), 2, "a confiança do Caio volta")
	assert_eq(loaded.trust_of(&"lia"), -3, "a da Lia também")
	assert_eq(loaded.trust_level(&"lia"), StoryState.TrustLevel.LOW, "com o mesmo nível")
	assert_true(loaded.chose(&"cena_7", &"levar_a_mochila"), "a escolha volta")
	assert_eq(loaded.choice_count(), 1, "e só ela")
	assert_eq(JSON.stringify(loaded.to_dict()), text, "gravar de novo dá o mesmo texto")


func test_bad_saved_entries_are_skipped_and_reported() -> void:
	var data := {
		"flags": ["bom", 7, ""],
		"trust": {"caio": 99, "lia": "muita"},
		"choices": [{"dialogue": "cena", "choice": "a"}, {"dialogue": "cena"}, "texto"],
	}
	var problems := PackedStringArray()
	var loaded := StoryState.from_dict(data, problems)
	assert_true(loaded.has_flag(&"bom"), "o marco válido é mantido")
	assert_eq(loaded.trust_of(&"caio"), 5, "a confiança fora do limite é trazida para dentro")
	assert_eq(loaded.trust_of(&"lia"), 0, "a confiança que não é número é ignorada")
	assert_eq(loaded.choice_count(), 1, "só a escolha completa é mantida")
	assert_eq(problems.size(), 5, "cada entrada ignorada vira um problema")


func test_wrong_shapes_do_not_break_loading() -> void:
	var problems := PackedStringArray()
	var loaded := StoryState.from_dict({"flags": "x", "trust": [], "choices": 3}, problems)
	assert_eq(problems.size(), 3, "os três campos com o tipo errado são apontados")
	assert_eq(loaded.choice_count(), 0, "e o estado vem vazio")
	var empty := StoryState.from_dict({})
	assert_eq(empty.choice_count(), 0, "um dicionário vazio dá uma história em branco")
	assert_eq(empty.trust_of(&"caio"), 0, "sem confiança guardada")


func test_discoveries_are_kept_once_and_saved() -> void:
	assert_true(_state.discover(&"ovo_frito", "Fogão: Ovo → Ovo frito"), "a primeira vez entra")
	assert_false(_state.discover(&"ovo_frito", "outro texto"), "a segunda não")
	assert_false(_state.discover(&"", "sem id"), "sem id, não")
	_state.discover(&"torrada", "x".repeat(500))
	assert_eq(_state.discoveries()[0], "Fogão: Ovo → Ovo frito", "o texto da primeira fica")
	assert_eq(
		_state.discoveries()[1].length(), StoryState.MAX_DISCOVERY_LENGTH, "o texto é cortado"
	)
	var text := JSON.stringify(_state.to_dict())
	var problems := PackedStringArray()
	var loaded := StoryState.from_dict(JSON.parse_string(text) as Dictionary, problems)
	assert_eq(problems.size(), 0, "o catálogo volta sem problemas")
	assert_true(loaded.has_discovery(&"torrada"), "com as descobertas")
	assert_eq(loaded.discoveries(), _state.discoveries(), "na mesma ordem")
	var bad := PackedStringArray()
	var partial := StoryState.from_dict(
		{"discoveries": [{"id": "a", "text": "A"}, {"id": 3}, "x"]}, bad
	)
	assert_eq(partial.discoveries().size(), 1, "só a descoberta completa é mantida")
	assert_eq(bad.size(), 2, "as outras viram problemas")


func test_places_and_people_are_kept_once_and_saved() -> void:
	assert_true(_state.visit(&"bairro", "O bairro"), "a primeira visita entra")
	assert_false(_state.visit(&"bairro", "Outro nome"), "a segunda não")
	assert_false(_state.visit(&"", "Sem id"), "sem id, não")
	assert_true(_state.has_visited(&"bairro"), "o lugar fica visitado")
	assert_true(_state.meet(&"nair", "Professora Nair"), "alguém conhecido entra")
	assert_false(_state.meet(&"nair", "Nair"), "uma vez só")
	assert_true(_state.has_met(&"nair"), "e fica conhecido")
	var problems := PackedStringArray()
	var text := JSON.stringify(_state.to_dict())
	var loaded := StoryState.from_dict(JSON.parse_string(text) as Dictionary, problems)
	assert_eq(problems.size(), 0, "volta sem problemas")
	assert_eq(loaded.visited_places(), PackedStringArray(["O bairro"]), "com os lugares")
	assert_eq(loaded.people(), PackedStringArray(["Professora Nair"]), "e as pessoas")
	var old := StoryState.from_dict({"flags": []}, problems)
	assert_eq(problems.size(), 0, "um save de antes das listas carrega sem problema")
	assert_eq(old.visited_places().size(), 0, "sem lugares")
	var bad := PackedStringArray()
	StoryState.from_dict({"places": "x", "people": [{"id": ""}, 3]}, bad)
	assert_eq(bad.size(), 3, "lista com tipo errado e entradas inválidas viram problemas")


func test_storages_keep_what_was_put_in_and_are_saved() -> void:
	var fridge := _state.storage(&"casa_geladeira")
	assert_true(fridge == _state.storage(&"casa_geladeira"), "o mesmo id é o mesmo armazém")
	assert_true(fridge.is_empty(), "começa vazio")
	var news := [0]
	_state.changed.connect(func() -> void: news[0] += 1)
	fridge.add(ItemCatalog.find(&"ovo"), 2)
	fridge.add(ItemCatalog.find(&"panela"), 1, 2)
	assert_true(news[0] > 0, "guardar avisa a história, para o salvamento")
	_state.storage(&"casa_armario")
	var problems := PackedStringArray()
	var text := JSON.stringify(_state.to_dict())
	var loaded := StoryState.from_dict(JSON.parse_string(text) as Dictionary, problems)
	assert_eq(problems.size(), 0, "volta sem problemas")
	var box := loaded.storage(&"casa_geladeira")
	assert_eq(box.count_of(&"ovo"), 2, "com os ovos")
	assert_eq(box.count_of(&"panela"), 1, "e a panela")
	var pan_slot := 1 if box.stack_at(1) != null else 0
	assert_eq(box.stack_at(pan_slot).water_left, 2, "com a água que tinha")
	assert_false(text.contains("casa_armario"), "armazém vazio não vai para o save")
	var old := StoryState.from_dict({"flags": []}, problems)
	assert_eq(problems.size(), 0, "um save de antes dos armazéns carrega sem problema")
	assert_true(old.storage(&"casa_geladeira").is_empty(), "com tudo vazio")


func test_bad_storages_in_a_save_are_ignored() -> void:
	var bad := PackedStringArray()
	StoryState.from_dict({"storages": "x"}, bad)
	assert_eq(bad.size(), 1, "armazéns que não são um dicionário viram problema")
	bad.clear()
	var long_id := "a".repeat(StoryState.MAX_STORAGE_ID_LENGTH + 1)
	var loaded := StoryState.from_dict({"storages": {"": [], long_id: [], "ok": "x"}}, bad)
	assert_eq(bad.size(), 3, "nome vazio, nome longo demais e conteúdo errado")
	assert_true(loaded.storage(&"ok").is_empty(), "o conteúdo errado vira armazém vazio")
	var many := {}
	for index: int in StoryState.MAX_STORAGES + 3:
		many["armazem_%d" % index] = []
	bad.clear()
	StoryState.from_dict({"storages": many}, bad)
	assert_eq(bad.size(), 1, "armazéns a mais são ignorados de uma vez")
