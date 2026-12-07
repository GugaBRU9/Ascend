extends TestCase
## RF11: o formato do save. Ida e volta sem perda; arquivo de outro jogo ou de versão nova
## é recusado; campos ruins voltam ao seguro, com o motivo.


func test_round_trip() -> void:
	var game := _sample()
	var problems := PackedStringArray()
	var back := SaveGame.from_dict(game.to_dict(), problems)
	assert_true(problems.is_empty(), "sem problemas: %s" % ", ".join(problems))
	assert_eq(back.saved_at, 1700000000, "data")
	assert_almost(back.playtime, 754.5, "tempo de jogo", 0.001)
	assert_true(back.permadeath, "modo")
	assert_eq(back.place, "Sala de testes, Fogueira", "lugar")
	assert_eq(back.rest_point, &"fogueira", "ponto de descanso")
	assert_vector_almost(back.position_m, Vector2(3.5, 4.0), "posição", 0.001)
	assert_eq(back.discovered.size(), 2, "descobertos")
	assert_eq(back.discovered[1], &"barraca", "na ordem")
	assert_eq(back.level(), 2, "nível, da evolução")
	assert_eq(back.objective.get("id"), "sala_leva", "objetivo")
	assert_eq(back.quick_slots[0], "curativo", "atalhos")
	assert_eq(back.members.size(), 1, "uma ficha")
	assert_eq(back.level_id, &"predio", "o lugar")
	assert_eq(back.summary(), "Nível 2 · Sala de testes, Fogueira · 12 min · permadeath", "resumo")


func test_other_files_are_refused() -> void:
	var problems := PackedStringArray()
	assert_eq(SaveGame.from_dict({"format": "outro"}, problems), null, "outro formato")
	var newer := _sample().to_dict()
	newer["version"] = SaveGame.VERSION + 1
	assert_eq(SaveGame.from_dict(newer, problems), null, "versão mais nova")
	assert_eq(problems.size(), 2, "cada recusa diz o motivo")


func test_bad_fields_fall_back_safely() -> void:
	var data := _sample().to_dict()
	data["playtime"] = -5.0
	data["position"] = ["x", 2]
	data["discovered"] = "fogueira"
	data["evolution"] = {"level": 999, "xp": 0}
	data["members"] = [{"id": "caio", "health": 50, "extra": "x"}, 3]
	var problems := PackedStringArray()
	var game := SaveGame.from_dict(data, problems)
	assert_true(game != null, "um campo ruim não recusa o save inteiro")
	assert_almost(game.playtime, 0.0, "tempo negativo vira 0", 0.001)
	assert_vector_almost(game.position_m, Vector2.ZERO, "posição inválida vira 0", 0.001)
	assert_true(game.discovered.is_empty(), "lista inválida fica vazia")
	assert_eq(game.level(), EvolutionTuning.shared().level_cap, "nível limitado ao máximo")
	assert_eq(game.members.size(), 1, "a ficha que não é dicionário sai")
	assert_false(game.members[0].has("extra"), "campos desconhecidos da ficha saem")
	assert_true(problems.size() >= 4, "e cada correção é apontada")


func test_the_place_is_checked() -> void:
	var legacy := _sample().to_dict()
	legacy.erase("level")
	var problems := PackedStringArray()
	var game := SaveGame.from_dict(legacy, problems)
	assert_eq(game.level_id, Places.TEST_ROOM, "save de antes dos lugares é da sala de testes")
	assert_true(problems.is_empty(), "e isso não é um problema")
	var unknown := _sample().to_dict()
	unknown["level"] = "../../menus/main_menu"
	game = SaveGame.from_dict(unknown, problems)
	assert_eq(game.level_id, Places.START, "lugar desconhecido volta ao começo")
	assert_eq(problems.size(), 1, "e é apontado")
	var travel := _sample()
	travel.entry = &"escada"
	assert_false(travel.to_dict().has("entry"), "a entrada da viagem não vai para o disco")


func _sample() -> SaveGame:
	var game := SaveGame.new()
	game.level_id = &"predio"
	game.saved_at = 1700000000
	game.playtime = 754.5
	game.permadeath = true
	game.place = "Sala de testes, Fogueira"
	game.rest_point = &"fogueira"
	game.position_m = Vector2(3.5, 4.0)
	game.discovered.append(&"fogueira")
	game.discovered.append(&"barraca")
	var story := StoryState.new()
	story.set_flag(&"marco_teste")
	game.story = story.to_dict()
	game.objective = Objective.to_dict(Objective.new(&"sala_leva", "Acabe com a leva."))
	var evolution := EvolutionState.new()
	evolution.gain_xp(20)
	game.evolution = evolution.to_dict()
	game.quick_slots.assign(["curativo", "", "", ""])
	game.members.append({"id": "protagonista", "health": 80.0})
	return game
