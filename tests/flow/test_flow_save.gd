extends FlowCase
## Fluxo da etapa 9: o ponto de descanso (SB11 e SB12), o salvamento (RF11 e RF11.2) e a
## morte (RF10, RF10.1 e CB09). O menu do ponto de descanso salva, descansa, viaja e abre
## a bancada; um save carregado devolve o grupo como estava; a morte volta ao último save,
## e no permadeath apaga o save. Entrada simulada e física real; os saves vão para a pasta
## dos testes.

const START := Vector2(10.0, 10.0)
const FIRE_POINT := Vector2(10.0, 8.0)
const TENT_POINT := Vector2(30.0, 8.0)

var _player: Player
var _field: EnemyField
var _party: Party
var _director: SaveDirector
var _menus: GameMenus
var _fire: RestPoint
var _tent: RestPoint
var _notices: PackedStringArray = PackedStringArray()
var _requests: PackedStringArray = PackedStringArray()


func before_each() -> void:
	_notices.clear()
	_requests.clear()
	if not Notices.posted.is_connected(_on_notice):
		Notices.posted.connect(_on_notice)
	_player = spawn_player(START)
	_field = spawn_field(_player)
	_party = spawn_party(_player, _field)
	_party.add_companion(companion_data(CAIO_PATH), START + Vector2(-1.0, 0.5))
	_director = SaveDirector.new()
	_director.player = _player
	_director.party = _party
	_director.place_name = "Sala"
	world.add_child(_director)
	_fire = _rest_point(&"fogueira", "Fogueira", FIRE_POINT)
	_tent = _rest_point(&"barraca", "Barraca", TENT_POINT)
	_menus = GameMenus.new()
	_menus.player = _player
	_menus.party = _party
	_menus.save_director = _director
	world.add_child(_menus)
	_director.restart_requested.connect(func() -> void: _requests.append("recomeçar"))
	_director.main_menu_requested.connect(func() -> void: _requests.append("menu"))
	Session.start_new(0, false)


func test_new_game_saves_at_the_start() -> void:
	_director.begin()
	assert_true(Session.store.has(0), "uma partida nova salva logo ao começar (RF11.2)")
	assert_true(_notices.has(SaveDirector.SAVED_NOTICE), "com aviso")
	Story.reach_milestone(&"marco_teste")
	var game := Session.store.read(0, PackedStringArray())
	assert_true(game.story["flags"].has("marco_teste"), "cada marco da história salva sozinho")


func test_rest_menu_saves_and_rests() -> void:
	_director.begin()
	_player.health.damage(40.0)
	assert_true(_menus.open_rest(_fire), "Interagir na fogueira abre o menu dela")
	await frames(3)
	var rest := _menus.rest
	assert_true(tree.paused, "o menu pausa o jogo (UI06)")
	assert_true(_director.is_discovered(&"fogueira"), "e o ponto fica descoberto (SB12)")
	assert_true(_notices.has("Ponto de descanso descoberto: Fogueira"), "com aviso")
	assert_eq(rest.list().value_of(RestMenu.SAVE), "espaço 1", "Salvar diz o espaço")
	assert_false(_enabled(rest.list(), RestMenu.TRAVEL), "sem outro lugar, Viajar fica apagado")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(rest.feedback_text(), "Jogo salvo no espaço 1.", "Salvar grava (RF11.1)")
	var game := Session.store.read(0, PackedStringArray())
	assert_eq(game.rest_point, &"fogueira", "no ponto de descanso")
	assert_eq(game.place, "Sala, Fogueira", "com o nome do lugar")
	await _tap_ui(InputScheme.MOVE_DOWN)
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(
		rest.feedback_text().begins_with("Sem descanso: falta 2 de água e 2 de comida"),
		"sem água e comida, a vida não volta (SB08)"
	)
	assert_true(rest.feedback_text().ends_with("Jogo salvo no espaço 1."), "mas o jogo salva")
	_give_supplies(2)
	await _tap_ui(MenuInput.ACCEPT)
	assert_almost(
		_player.health.current, _player.health.max_health(), "com elas, a vida volta", 0.01
	)
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(rest.is_open(), "Voltar fecha o menu")


func test_resting_at_full_health_spends_nothing() -> void:
	_director.begin()
	_give_supplies(2)
	assert_true(_menus.open_rest(_fire), "a fogueira abre o menu")
	await frames(3)
	var rest := _menus.rest
	assert_eq(
		rest.list().value_of(RestMenu.REST),
		RestMenu.REST_NOT_NEEDED,
		"com todos de vida cheia, a linha diz que só salva"
	)
	rest.list().select_id(RestMenu.REST)
	await _tap_ui(MenuInput.ACCEPT)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_player.survivor.backpack.water(), 2, "dois apertos não gastam água")
	assert_eq(_player.survivor.backpack.food(), 2, "nem comida")
	assert_true(rest.feedback_text().begins_with(RestMenu.NOTHING_SPENT), "e o retorno diz isso")
	assert_true(rest.feedback_text().ends_with("Jogo salvo no espaço 1."), "mas o jogo salva")
	_player.health.damage(30.0)
	rest.close_menu()
	await frames(10)
	assert_true(_menus.open_rest(_fire), "de novo, ferido")
	await frames(3)
	assert_eq(rest.list().value_of(RestMenu.REST), RestMenu.REST_COST, "agora o descanso custa")


func test_workbench_and_respec_open_from_the_rest_menu() -> void:
	_director.begin()
	_menus.open_rest(_fire)
	await frames(3)
	_menus.rest.list().select_id(RestMenu.WORKBENCH)
	await _tap_ui(MenuInput.ACCEPT)
	await frames(4)
	assert_false(_menus.rest.is_open(), "Bancada fecha o menu do ponto de descanso")
	assert_true(_menus.socket.is_open(), "e abre a bancada")
	_menus.socket.close_menu()
	await frames(4)
	_menus.open_rest(_fire)
	await frames(3)
	_menus.rest.list().select_id(RestMenu.RESPEC)
	await _tap_ui(MenuInput.ACCEPT)
	await frames(4)
	assert_true(_menus.character.is_open(), "Redistribuir pontos abre o Personagem")
	assert_eq(_menus.character.current_tab(), CharacterMenu.Tab.EVOLUTION, "na Evolução")
	assert_true(_menus.character.respec_allowed, "com a redistribuição liberada (RF05.1)")


func test_travel_between_discovered_points() -> void:
	_director.begin()
	_director.discover(_tent)
	_give_supplies(2)
	_menus.open_rest(_fire)
	await frames(3)
	var rest := _menus.rest
	assert_eq(rest.list().value_of(RestMenu.TRAVEL), "1 lugar", "um lugar para viajar")
	await _tap_ui(MenuInput.ACCEPT)
	assert_false(rest.feedback_text().is_empty(), "Salvar deixa um retorno na tela")
	rest.list().select_id(RestMenu.TRAVEL)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(rest.level(), 1, "Viajar abre os destinos (segundo nível)")
	assert_eq(rest.feedback_text(), "", "e tira o retorno da lista")
	assert_eq(rest.destination_list().item_at(0).label, "Barraca", "a barraca descoberta")
	await _tap_ui(MenuInput.ACCEPT)
	await frames(4)
	assert_false(rest.is_open(), "viajar fecha o menu")
	assert_vector_almost(
		_player.position_m(), _tent.arrival_m(), "o protagonista chega à barraca", 0.05
	)
	var caio := _party.member(&"caio")
	assert_true(caio.position_m().distance_to(_tent.arrival_m()) < 1.5, "e o Caio junto")
	assert_eq(RestRule.water(_party.survivors()), 0, "a viagem gasta água como um descanso")
	assert_true(_notices.has("Viagem até Barraca: -2 água, -2 comida."), "com aviso")


func test_a_loaded_game_comes_back_as_it_was() -> void:
	_director.begin()
	_director.discover(_tent)
	_player.gain_experience(20)
	_player.evolution.invest(EvolutionType.Kind.FIRE)
	_player.survivor.backpack.add(ItemCatalog.find(&"gaze"), 3)
	_player.quick_slots.assign(1, &"gaze")
	_player.survivor.injuries.add(Injury.Kind.CUT)
	_party.member(&"caio").survivor.health.damage(200.0)
	Story.state.set_flag(&"lembrar")
	Story.set_objective(Objective.new(&"teste", "Teste do save."))
	assert_eq(_director.save_at(_tent), "Jogo salvo no espaço 1.", "salva na barraca")
	# Tudo muda depois do save...
	_player.gain_experience(200)
	_player.survivor.backpack.clear()
	_player.survivor.injuries.clear()
	Story.reset()
	_player.global_position = START * GameConfig.PX_PER_M
	# ...e o save devolve o grupo como estava.
	var problems := PackedStringArray()
	assert_true(Session.load_slot(0, problems), "o espaço 1 carrega")
	var found := _director.apply(Session.take_pending())
	assert_true(found.is_empty(), "sem correções: %s" % ", ".join(found))
	assert_eq(_player.evolution.level, 2, "o nível volta")
	assert_eq(_player.evolution.points_in(EvolutionType.Kind.FIRE), 1, "e os pontos")
	assert_eq(_player.survivor.backpack.count_of(&"gaze"), 3, "a mochila volta")
	assert_eq(_player.quick_slots.id_at(1), &"gaze", "os atalhos voltam")
	assert_true(_player.survivor.injuries.has(Injury.Kind.CUT), "os ferimentos voltam")
	assert_true(Story.state.has_flag(&"lembrar"), "a história volta")
	assert_eq(Story.objective.id, &"teste", "e o objetivo")
	assert_true(_director.is_discovered(&"barraca"), "os lugares descobertos voltam")
	assert_vector_almost(_player.position_m(), _tent.arrival_m(), "o grupo volta à barraca", 0.05)
	var caio_health := _party.member(&"caio").survivor.health
	assert_almost(
		caio_health.current,
		caio_health.max_health() * SaveDirector.COMPANION_MIN_HEALTH_RATIO,
		"quem estava caído volta de pé, com um quarto da vida",
		0.01
	)


func test_death_returns_to_the_last_save() -> void:
	_director.begin()
	_player.gain_experience(20)
	_player.take_hit(enemy_hit(1000.0, START + Vector2.RIGHT))
	assert_true(_player.is_dead(), "o protagonista morre")
	await frames(int(SaveDirector.DEATH_DELAY * 60.0) + 5)
	var screen := _director.death_screen()
	assert_true(screen.is_open(), "a tela da morte aparece")
	assert_eq(screen.message(), DeathScreen.BACK_TO_SAVE, "dizendo que volta ao último save")
	assert_true(tree.paused, "com o jogo pausado")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_requests, PackedStringArray(["recomeçar"]), "Confirmar pede a volta (CB09)")
	var pending := Session.take_pending()
	assert_true(pending != null, "com o último save pronto para a cena")
	assert_eq(pending.level(), 1, "sem o que não foi salvo (RF10)")


func test_permadeath_erases_the_save() -> void:
	Session.start_new(1, true)
	_director.begin()
	assert_true(Session.store.has(1), "a partida em permadeath tem save")
	_player.take_hit(enemy_hit(1000.0, START + Vector2.RIGHT))
	assert_false(Session.store.has(1), "morrer apaga o save na hora (RF10.1)")
	await frames(int(SaveDirector.DEATH_DELAY * 60.0) + 5)
	assert_eq(_director.death_screen().message(), DeathScreen.PERMADEATH, "a tela diz isso")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_requests, PackedStringArray(["menu"]), "e o jogo volta ao menu principal")


func _on_notice(text: String) -> void:
	_notices.append(text)


func _rest_point(id: StringName, title: String, at_m: Vector2) -> RestPoint:
	var point := RestPoint.new()
	point.point_id = id
	point.display_name = title
	point.position = at_m * GameConfig.PX_PER_M
	world.add_child(point)
	_director.add_rest_point(point)
	return point


func _give_supplies(portions: int) -> void:
	var backpack := _player.survivor.backpack
	backpack.add(ItemCatalog.find(&"garrafa_agua"), portions)
	backpack.add(ItemCatalog.find(&"barra_cereal"), portions)


func _enabled(list: MenuList, id: StringName) -> bool:
	for index: int in list.size():
		if list.item_at(index).id == id:
			return list.item_at(index).enabled
	return false


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
