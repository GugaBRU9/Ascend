extends TestCase
## Os lugares do jogo: cada nome leva a uma cena que existe, e nome desconhecido não leva a
## caminho nenhum (um save não escolhe arquivo).


func test_every_place_has_a_scene() -> void:
	for place: StringName in Places.SCENES:
		var path := Places.path_of(place)
		assert_true(path.begins_with("res://src/"), "%s fica dentro do projeto" % place)
		assert_true(ResourceLoader.exists(path), "a cena de %s existe (%s)" % [place, path])
	assert_true(Places.has(Places.START), "o começo é um lugar")
	assert_true(Places.has(Places.COLD_OPEN), "a abertura a frio é um lugar")
	assert_true(Places.is_prologue(Places.COLD_OPEN), "e faz parte do prólogo")
	assert_true(Places.has(Places.TEST_ROOM), "a sala de testes é um lugar")


func test_unknown_places_lead_nowhere() -> void:
	for bad: StringName in [&"", &"nao_existe", &"../menus/main_menu", &"res://x.tscn"]:
		assert_false(Places.has(bad), "'%s' não é um lugar" % bad)
		assert_eq(Places.path_of(bad), "", "e não tem caminho")


func test_session_opens_the_place_of_the_pending_save() -> void:
	Session.reset()
	assert_eq(
		Session.scene_to_open(), Places.path_of(Places.COLD_OPEN), "sem save, a abertura a frio"
	)
	var game := SaveGame.new()
	game.level_id = &"rua_de_casa"
	Session.hand_over(game)
	assert_eq(Session.scene_to_open(), Places.path_of(&"rua_de_casa"), "com save, o lugar dele")
	assert_true(Session.peek_pending() == game, "olhar não entrega o save")
	assert_true(Session.take_pending() == game, "entregar devolve o mesmo save")
	Session.reset()


func test_the_crowbar_is_held_only_after_the_parking_lot() -> void:
	var state := StoryState.new()
	assert_false(Crowbar.is_held(&"apartamento", state), "o jogo começa de mão vazia")
	assert_false(Crowbar.is_held(&"instituto_queda", state), "na queda, ainda sem arma")
	assert_true(Crowbar.is_held(Places.TEST_ROOM, state), "fora do prólogo, já está na mão")
	state.set_flag(Crowbar.FLAG)
	assert_true(Crowbar.is_held(&"avenida", state), "pegou no estacionamento")
	var old := StoryState.new()
	old.set_flag(&"ficou_com_pe_de_cabra")
	assert_true(Crowbar.is_held(&"avenida", old), "um save antigo do resgate também vale")
	var returned := StoryState.new()
	returned.set_flag(&"pe_de_cabra_devolvido")
	assert_true(Crowbar.is_held(&"ruas_de_tras", returned), "e o da devolução na esquina")
	assert_false(Crowbar.is_held(&"avenida", null), "sem história, no prólogo, não")


func test_the_move_hint_shows_the_four_keys() -> void:
	assert_eq(InputPrompts.move_hint("mover", false), "[WASD] mover", "no teclado, WASD")
	var pad := InputPrompts.move_hint("mover", true)
	assert_true(pad.ends_with(" mover") and pad.begins_with("["), "no controle, o analógico")
