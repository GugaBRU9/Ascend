extends TestCase
## Os lugares do jogo: cada nome leva a uma cena que existe, e nome desconhecido não leva a
## caminho nenhum (um save não escolhe arquivo).


func test_every_place_has_a_scene() -> void:
	for place: StringName in Places.SCENES:
		var path := Places.path_of(place)
		assert_true(path.begins_with("res://src/"), "%s fica dentro do projeto" % place)
		assert_true(ResourceLoader.exists(path), "a cena de %s existe (%s)" % [place, path])
	assert_true(Places.has(Places.START), "o começo é um lugar")
	assert_true(Places.has(Places.TEST_ROOM), "a sala de testes é um lugar")


func test_unknown_places_lead_nowhere() -> void:
	for bad: StringName in [&"", &"nao_existe", &"../menus/main_menu", &"res://x.tscn"]:
		assert_false(Places.has(bad), "'%s' não é um lugar" % bad)
		assert_eq(Places.path_of(bad), "", "e não tem caminho")


func test_session_opens_the_place_of_the_pending_save() -> void:
	Session.reset()
	assert_eq(Session.scene_to_open(), Places.path_of(Places.START), "sem save, o começo")
	var game := SaveGame.new()
	game.level_id = &"rua_de_casa"
	Session.hand_over(game)
	assert_eq(Session.scene_to_open(), Places.path_of(&"rua_de_casa"), "com save, o lugar dele")
	assert_true(Session.peek_pending() == game, "olhar não entrega o save")
	assert_true(Session.take_pending() == game, "entregar devolve o mesmo save")
	Session.reset()
