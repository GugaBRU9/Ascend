extends StoryCase
## Os lugares das cenas 0 a 2 do prólogo, montados como no jogo: a abertura a frio, a
## abertura no escuro com a dica de andar, o celular e o pão que liberam a porta, a cozinha
## sem menus de manhã, a troca de lugar que leva o grupo como está, a conversa obrigatória
## com a Dona Zélia, o brilho no céu no ponto, o ônibus e a torneira que seca.

const COLD_OPEN: PackedScene = preload("res://src/places/abertura.tscn")
const APARTMENT: PackedScene = preload("res://src/places/apartamento.tscn")
const APARTMENT_SCRIPT := preload("res://src/places/apartamento.gd")
const BUILDING: PackedScene = preload("res://src/places/predio.tscn")
const STREET: PackedScene = preload("res://src/places/rua_de_casa.tscn")
const AFTERNOON_HOME: PackedScene = preload("res://src/places/apartamento_tarde.tscn")
const SIEGED_HOME: PackedScene = preload("res://src/places/apartamento_cerco.tscn")
## Ao lado da cama, no quarto, e na frente da porta de saída, em metros.
const BEDSIDE_M := Vector2(2.6, 1.6)
const FRONT_DOOR_M := Vector2(13.0, 9.6)
## A abertura do apartamento inteira, em passos de física, com folga.
const OPENING_FRAMES: int = 280
## A abertura a frio inteira (uns 17 s), com folga.
const COLD_OPEN_FRAMES: int = 1080
## A conversa do ponto sobre o brilho no céu: as duas falas, com folga.
const SKY_FRAMES: int = 200

var _notices: PackedStringArray = PackedStringArray()


func test_the_cold_open_plays_without_control_and_never_saves() -> void:
	Session.start_new(0, false)
	var level := open_level(COLD_OPEN)
	await frames(2)
	assert_false(level.cutscene.has_control(), "sem controle do começo ao fim")
	assert_false(level.hud.visible, "sem HUD")
	assert_eq(level.menus.process_mode, Node.PROCESS_MODE_DISABLED, "e sem menus")
	assert_eq(level.party.members().size(), 2, "o Caio e a Lia no terraço")
	assert_false(Story.state.has_flag(&"grupo_caio"), "sem entrar na história da partida")
	assert_false(Story.state.has_flag(&"grupo_lia"), "nenhum dos dois")
	assert_false(Session.store.has(0), "a abertura a frio não salva")
	var talk := await play(level, COLD_OPEN_FRAMES)
	assert_true(talk.size() >= 4, "as batidas e as falas são uma conversa, lida até o fim")
	assert_true(level.is_done(), "ela acaba sozinha")
	assert_false(Session.store.has(0), "nem no fim")
	assert_true(Session.peek_pending() == null, "e não deixa save pendente")


func test_the_cold_open_can_be_skipped() -> void:
	Session.start_new(0, false)
	var level := open_level(COLD_OPEN)
	await frames(2)
	await tap(MenuInput.ACCEPT)
	assert_false(level.is_done(), "o aperto do Novo jogo não pula nada")
	await frames(40)
	await tap(MenuInput.ACCEPT)
	await frames(1)
	assert_true(level.is_done(), "confirmar pula a abertura")
	assert_false(Session.store.has(0), "sem salvar")
	var again := open_level(COLD_OPEN)
	await frames(40)
	await tap(MenuInput.BACK)
	await frames(1)
	assert_true(again.is_done(), "voltar também pula")


func test_the_apartment_opens_in_the_dark_and_hands_over_control() -> void:
	_listen_to_notices()
	Session.start_new(0, false)
	var level := open_level(APARTMENT)
	await frames(1)
	assert_vector_almost(
		position_m(level.player), Vector2(2.6, 1.6), "acorda ao lado da cama", 0.05
	)
	assert_true(level.cutscene.is_covered(), "a tela começa no escuro")
	assert_false(level.cutscene.has_control(), "sem controle durante a abertura")
	assert_eq(level.cutscene.title_text(), "Dia 0, quarta-feira, 6h40", "com a data")
	assert_eq(Story.objective.id, &"ler_o_celular", "o primeiro objetivo é o celular")
	assert_true(Story.objective.has_target, "com a seta até ele")
	var saved := Session.store.read(0, PackedStringArray())
	assert_true(saved != null, "a partida nova salva logo ao começar (RF11.2)")
	if saved != null:
		assert_eq(saved.level_id, &"apartamento", "no apartamento")
		assert_eq(saved.objective.get("id"), "ler_o_celular", "e já com o objetivo")
	await frames(OPENING_FRAMES)
	assert_false(level.cutscene.is_covered(), "a tela clareia")
	assert_true(level.cutscene.has_control(), "e o controle volta")
	assert_eq(level.cutscene.title_text(), "", "o letreiro some")
	assert_true(_notices.has("[WASD] mover"), "com a dica de andar, mostrando as teclas")
	_stop_listening()


func test_the_bedroom_opens_onto_the_living_room() -> void:
	# A estante da TV já tampou a única porta do quarto: nada no mapa pode fechar o caminho
	# da cama até a porta de saída, nas três versões do apartamento.
	for scene: PackedScene in [APARTMENT, AFTERNOON_HOME, SIEGED_HOME]:
		Session.start_new(0, false)
		var level := open_level(scene)
		await frames(Navigator.BUILD_DELAY_FRAMES + 3)
		var grid := level.navigator.grid
		assert_true(grid != null, "o mapa de caminhos de %s fica pronto" % level.name)
		if grid != null:
			var goals := PackedInt32Array([grid.index_at(FRONT_DOOR_M)])
			var field := FlowField.new(grid, goals)
			assert_true(
				field.distance_at(grid.index_at(BEDSIDE_M)) >= 0,
				"em %s dá para ir da cama até a porta de saída" % level.name
			)
		level.queue_free()
		await frames(2)


func test_the_phone_then_the_bread_unlock_the_door() -> void:
	Session.start_new(0, false)
	var level := open_level(APARTMENT)
	await frames(1)
	var door := level.piece("PortaDeSaida") as Exit
	assert_false(door.is_open(), "de barriga vazia, a porta não leva a lugar nenhum")
	assert_true(door.locked_comment.contains("pão na mesa"), "e diz o que falta")
	(level.piece("Celular") as Interactable).interact(level.player)
	assert_true(level.dialogue_box.is_open(), "o celular abre a mensagem do Caio")
	await finish_dialogue(level)
	assert_true(Story.state.has_flag(&"leu_o_celular"), "leu a mensagem")
	assert_eq(Story.objective.id, &"cafe_da_manha", "o objetivo vira comer")
	assert_eq(Story.objective.text, "Coma alguma coisa e vá para a prova.", "com o texto certo")
	assert_true(Story.objective.has_target, "com a seta até o pão")
	door.interact(level.player)
	assert_false(door.is_open(), "trancada, interagir só faz comentar")
	var said := await read_dialogue(level)
	assert_true(said.size() == 1 and said[0].contains("pão na mesa"), "na caixa de diálogo")
	level.player.survivor.health.damage(30.0)
	var hurt := level.player.survivor.health.current
	(level.piece("Pao") as Interactable).interact(level.player)
	assert_true(Story.state.has_flag(ItemActions.ATE_FLAG), "comer o pão marca que comeu")
	var bread := ItemCatalog.find(&"pao")
	assert_almost(
		level.player.survivor.health.digesting(), bread.meal_heal, "o pão começa a curar", 0.01
	)
	assert_eq(await read_dialogue(level), PackedStringArray(["Você: Pão de ontem. Serve."]), "pão")
	await frames(roundi(HealthModel.DIGEST_SECONDS * 60.0) + 10)
	assert_almost(
		level.player.survivor.health.current, hurt + bread.meal_heal, "o pão cura aos poucos", 0.01
	)
	assert_true(level.piece("Pao") == null, "o pão sai da mesa")
	assert_true(door.is_open(), "comeu: a porta libera")
	assert_eq(Story.objective.id, &"ir_para_faculdade", "o objetivo vira ir para a faculdade")
	assert_eq(Story.objective.text, "Vá para a faculdade: a prova é às 10h.", "com a hora")
	assert_true(Story.objective.has_target, "com a seta até a porta")
	var saved := Session.store.read(0, PackedStringArray())
	assert_true(saved != null and saved.objective.get("id") == "ir_para_faculdade", "e salva")


func test_the_morning_steps() -> void:
	assert_eq(APARTMENT_SCRIPT.morning_step(false, false), APARTMENT_SCRIPT.Step.PHONE, "começo")
	assert_eq(APARTMENT_SCRIPT.morning_step(true, false), APARTMENT_SCRIPT.Step.EAT, "leu: comer")
	# O celular é o motivo, não uma trava: comer antes de ler também libera a porta.
	assert_eq(APARTMENT_SCRIPT.morning_step(false, true), APARTMENT_SCRIPT.Step.DONE, "comeu")
	assert_eq(APARTMENT_SCRIPT.morning_step(true, true), APARTMENT_SCRIPT.Step.DONE, "as duas")


func test_the_morning_kitchen_has_no_menus() -> void:
	var level := open_level(APARTMENT)
	await frames(1)
	for piece_name: String in ["Geladeira", "Armario", "Fogao", "Balcao"]:
		var piece := level.get_node_or_null("Pontos/" + piece_name)
		assert_true(piece is PointOfInterest, "de manhã, %s só comenta" % piece_name)
	var cupboard := level.get_node("Pontos/Armario") as PointOfInterest
	assert_true(cupboard.comment.contains("café"), "o pote de café vazio é piada")
	assert_eq(
		(level.get_node("Pontos/Geladeira") as PointOfInterest).comment,
		"Sem tempo pra cozinhar. Tem pão na mesa.",
		"a cozinha manda para o pão"
	)
	for node: Node in level.find_children("*", "SupplyCache", true, false):
		assert_false(true, "nenhum armazém de manhã (%s)" % node.name)
	for node: Node in level.find_children("*", "CraftStation", true, false):
		assert_false(true, "nenhuma bancada de manhã (%s)" % node.name)


func test_passing_through_the_living_room_turns_the_tv_on() -> void:
	var level := open_level(APARTMENT)
	await play(level, OPENING_FRAMES)
	var zone := level.piece("PassouPelaSala") as TriggerZone
	assert_true(zone.armed, "a TV está no caminho obrigatório")
	_place_player(level, position_m(zone))
	await frames(3)
	assert_true(level.dialogue_box.is_open(), "passar pela sala liga a TV, numa conversa")
	assert_eq(level.dialogue_box.speaker_text(), "TV", "quem fala primeiro é a TV")
	var lines := await read_dialogue(level)
	assert_true(lines[0].contains("asteroide"), "o documentário do asteroide")
	assert_true(lines[lines.size() - 1].begins_with("Você:"), "e o protagonista responde")
	_place_player(level, BEDSIDE_M)
	await frames(3)
	_place_player(level, position_m(zone))
	await frames(3)
	assert_false(level.dialogue_box.is_open(), "passar de novo não repete a TV")


func _place_player(level: GameLevel, spot_m: Vector2) -> void:
	level.player.global_position = spot_m * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()


func test_the_fridge_is_a_storage_to_take_and_put_back() -> void:
	var level := open_level(AFTERNOON_HOME)
	await frames(1)
	var fridge := level.get_node("Moveis/Geladeira/Armazem") as SupplyCache
	var menu := level.menus.storage
	var backpack := level.player.survivor.backpack
	backpack.add(ItemCatalog.find(&"leite"), 1)
	backpack.add(ItemCatalog.find(&"ovo"), 2)
	await use(level, fridge)
	assert_true(menu.is_open(), "abrir a geladeira mostra a tela do armazém")
	assert_eq(menu.title_text(), "Geladeira", "com o nome dela")
	assert_eq(fridge.storage().count_of(&"ovo"), 3, "de tarde, ela tem a comida de casa")
	assert_eq(fridge.storage().count_of(&"leite"), 1, "com leite")
	var milk_slot := _slot_of(backpack, &"leite")
	assert_eq(menu.store(milk_slot), 1, "guardar o leite")
	assert_eq(backpack.count_of(&"leite"), 0, "ele sai da mochila")
	assert_eq(fridge.storage().count_of(&"leite"), 2, "e entra na geladeira")
	assert_true(menu.feedback_text().begins_with("Guardou:"), "a tela diz o que guardou")
	assert_eq(menu.store(_slot_of(backpack, &"ovo")), 2, "guardar os ovos")
	assert_eq(menu.take_all(), 10, "pegar tudo: pão, manteiga, ovos e leite")
	assert_eq(backpack.count_of(&"ovo"), 5, "cinco ovos na mochila")
	assert_true(fridge.storage().is_empty(), "a geladeira fica vazia")
	assert_true(menu.feedback_text().begins_with("Pegou:"), "a tela diz o que pegou")
	assert_eq(menu.store(_slot_of(backpack, &"leite")), 2, "o leite volta")
	menu.close_menu()
	# Voltar ao apartamento (outra cena, a mesma história): o que foi guardado continua lá.
	level.queue_free()
	await frames(1)
	var again := open_level(AFTERNOON_HOME)
	await frames(1)
	var same_fridge := again.get_node("Moveis/Geladeira/Armazem") as SupplyCache
	await use(again, same_fridge)
	assert_eq(same_fridge.storage().count_of(&"leite"), 2, "o leite continua guardado")
	assert_eq(same_fridge.storage().count_of(&"ovo"), 0, "sem estoque novo")
	again.menus.storage.close_menu()


func test_the_storage_screen_moves_stacks_with_the_controls() -> void:
	var level := open_level(AFTERNOON_HOME)
	await frames(1)
	var cupboard := level.get_node("Pontos/Panelas") as SupplyCache
	cupboard.enabled = true
	var menu := level.menus.storage
	var backpack := level.player.survivor.backpack
	await use(level, cupboard)
	assert_eq(menu.title_text(), "Armário", "o armário também é um armazém")
	var list := menu.list()
	assert_eq(list.selected_id(), StorageMenu.TAKE_ALL, "abre em Pegar tudo")
	assert_false(list.item_at(1).enabled, "o título da seção não é escolhível")
	list.select_id(&"dentro_0")
	var first := cupboard.storage().stack_at(0).item.id
	menu.call("_activate", list.selected_id())
	assert_true(backpack.count_of(first) > 0, "confirmar numa linha de dentro pega a pilha")
	assert_eq(list.selected_id(), &"dentro_1", "e a marca fica na linha de baixo")
	var water_pan := ItemCatalog.find(&"panela")
	backpack.add(water_pan, 1, 2)
	var pan_slot := _slot_with_water(backpack, &"panela", 2)
	menu.call("_activate", StringName(StorageMenu.BACKPACK_PREFIX + str(pan_slot)))
	var box := cupboard.storage()
	var stored_slot := _slot_with_water(box, &"panela", 2)
	assert_true(stored_slot >= 0, "confirmar numa linha da mochila guarda a panela com água")
	backpack.add(water_pan, Backpack.SLOTS, 0)
	assert_eq(menu.take(stored_slot), 0, "com a mochila cheia, nada vem")
	assert_eq(menu.feedback_text(), StorageMenu.FULL_BACKPACK, "e a tela avisa")
	assert_eq(_slot_with_water(box, &"panela", 2), stored_slot, "a panela fica no armário")
	await frames(2)
	await tap(MenuInput.BACK)
	await frames(2)
	assert_false(menu.is_open(), "voltar fecha a tela")


# O espaço da primeira pilha de `item_id` em `box` com `water` porções de água, ou -1.
func _slot_with_water(box: Backpack, item_id: StringName, water: int) -> int:
	for slot: int in Backpack.SLOTS:
		var stack := box.stack_at(slot)
		if stack != null and stack.item.id == item_id and stack.water_left == water:
			return slot
	return -1


func _listen_to_notices() -> void:
	_notices.clear()
	if not Notices.posted.is_connected(_on_notice):
		Notices.posted.connect(_on_notice)


func _stop_listening() -> void:
	if Notices.posted.is_connected(_on_notice):
		Notices.posted.disconnect(_on_notice)


func _on_notice(text: String) -> void:
	_notices.append(text)


# O espaço da primeira pilha do item `item_id` em `box`, ou -1.
func _slot_of(box: Backpack, item_id: StringName) -> int:
	for slot: int in Backpack.SLOTS:
		var stack := box.stack_at(slot)
		if stack != null and stack.item.id == item_id:
			return slot
	return -1


func test_travel_takes_the_group_as_it_is_to_the_entry() -> void:
	Session.start_new(0, false)
	var home := open_level(APARTMENT)
	await frames(1)
	Story.state.set_flag(&"tentou_cafe")
	Story.state.set_flag(ItemActions.ATE_FLAG)
	home.player.survivor.backpack.add(ItemCatalog.find(&"pao"), 2)
	home.player.survivor.health.damage(30.0)
	Session.hand_over(home.director.capture_for_travel(&"predio", &"porta_apartamento"))
	home.queue_free()
	await frames(1)
	var hall := open_level(BUILDING)
	await frames(2)
	assert_vector_almost(position_m(hall.player), Vector2(2.5, 1.6), "chega pela porta", 0.05)
	assert_eq(hall.player.survivor.backpack.count_of(&"pao"), 2, "com a mochila como estava")
	assert_almost(hall.player.survivor.health.current, 70.0, "e a vida também", 0.01)
	assert_true(Story.state.has_flag(&"cafe_tomado"), "a história vem junto")
	assert_eq(Story.objective.id, &"pegar_onibus", "o objetivo vira pegar o ônibus")
	assert_true(hall.cutscene.is_covered(), "a cena 2 abre no escuro, com a hora")
	var saved := Session.store.read(0, PackedStringArray())
	assert_true(saved != null and saved.level_id == &"predio", "e salva no corredor")
	assert_true(Session.peek_pending() == null, "o save da viagem foi usado uma vez só")


func test_dona_zelia_stops_the_way_to_the_stairs() -> void:
	Story.state.set_flag(&"marco_saiu_de_casa")
	var hall := open_level(BUILDING)
	await frames(1)
	var zone := hall.piece("PertoDaZelia") as TriggerZone
	assert_true(zone != null and zone.armed, "ela está no caminho da escada")
	zone.entered.emit(hall.player)
	assert_true(hall.dialogue_box.is_open(), "passar por ela abre a conversa")
	await finish_dialogue(hall, 0)
	assert_true(Story.state.has_flag(&"zelia_bom_dia"), "a conversa fica na história")
	assert_true(Story.state.chose(&"zelia_bom_dia", &"conversar"), "com a resposta escolhida")
	zone.entered.emit(hall.player)
	assert_false(hall.dialogue_box.is_open(), "passar de novo não repete a conversa")


func test_the_stop_talks_about_the_glow_in_the_sky() -> void:
	var street := open_level(STREET)
	await frames(1)
	(street.piece("PontoDeOnibus") as TriggerZone).entered.emit(street.player)
	var lines := await play(street, SKY_FRAMES)
	assert_true(lines.size() >= 2, "a conversa do ponto aparece na caixa")
	assert_true(lines[0].begins_with("Senhora: Viu o clarão"), "a senhora fala do clarão")
	assert_true(lines[1].begins_with("Garoto:"), "o garoto responde")


func test_dona_zelia_talks_once_with_two_answers() -> void:
	var hall := open_level(BUILDING)
	await frames(1)
	var zelia := hall.piece("Zelia") as Npc
	zelia.talked.emit(hall.player)
	assert_true(hall.dialogue_box.is_open(), "falar com ela abre o diálogo")
	var problems := PackedStringArray()
	var dialogue := DialogueLoader.load_named("zelia_bom_dia", problems)
	var runner := DialogueRunner.new()
	var state := StoryState.new()
	var lines: Array[String] = []
	runner.line_shown.connect(func(line: DialogueLine) -> void: lines.append(line.text))
	runner.start(dialogue, state)
	while runner.is_active() and not runner.is_choosing():
		runner.advance()
	assert_eq(runner.choices().size(), 2, "duas respostas")
	runner.choose(1)
	while runner.is_active():
		runner.advance()
	assert_true(lines.back().contains("come alguma coisa"), "nos dois caminhos ela manda comer")
	assert_true(state.chose(&"zelia_bom_dia", &"atrasado"), "a escolha fica na história")
	lines.clear()
	runner.start(dialogue, state)
	while runner.is_active() and not runner.is_choosing():
		runner.advance()
	assert_false(runner.is_active(), "na segunda vez não há escolha")
	assert_eq(lines.size(), 1, "só uma fala curta")


func test_the_bus_comes_to_the_stop_and_takes_the_group_to_campus() -> void:
	var street := open_level(STREET)
	await frames(1)
	var board := street.piece("Embarcar") as Interactable
	assert_false(board.enabled, "sem ônibus, nada para embarcar")
	street.player.global_position = Vector2(22.0, 3.2) * GameConfig.PX_PER_M
	street.player.reset_physics_interpolation()
	await frames(3)
	var talk := await play(street, int((street.SKY_DELAY + 2.5 + 3.0) * 60.0) + 10)
	assert_true(talk.has("(O ônibus chega, lotado.)"), "o ônibus chega, numa narração")
	var bus := street.piece("Onibus") as Node2D
	assert_almost(bus.position.x / GameConfig.PX_PER_M, 22.0, "o ônibus para no ponto", 0.05)
	assert_true(board.enabled, "e dá para embarcar")
	assert_eq(Story.objective.id, &"embarcar", "o objetivo vira embarcar")
	var asked: Array[StringName] = []
	street.place_change_requested.connect(
		func(place: StringName, _entry: StringName) -> void: asked.append(place)
	)
	board.interact(street.player)
	assert_true(Story.state.has_flag(&"pegou_onibus"), "embarcou")
	assert_eq(asked, [&"instituto"] as Array[StringName], "e o ônibus leva ao instituto")
	var pending := Session.peek_pending()
	assert_true(pending != null and pending.level_id == &"instituto", "com o grupo como está")
	board.interact(street.player)
	assert_eq(asked.size(), 1, "embarcar de novo não pede outra viagem")


func test_a_missing_place_ends_the_playable_stretch() -> void:
	var street := open_level(STREET)
	await frames(1)
	street.end_of_stretch("avenida")
	await frames(70)
	assert_false(street.cutscene.has_control(), "o trecho acaba sem controle")
	assert_eq(street.cutscene.title_text(), "Fim do trecho jogável", "com o aviso do fim")


func test_a_limited_tap_runs_dry() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var party := spawn_party(player)
	var tap := WaterTap.new()
	tap.water_left = 4
	tap.party = party
	world.add_child(tap)
	player.survivor.backpack.add(ItemCatalog.find(&"panela"), 1, 0)
	player.survivor.backpack.add(ItemCatalog.find(&"balde"), 1, 0)
	var dried := [0]
	tap.ran_dry.connect(func() -> void: dried[0] += 1)
	tap.interact(player)
	assert_eq(player.survivor.backpack.water(), 4, "a torneira só tinha 4 porções (SB09)")
	assert_true(tap.is_dry(), "e secou")
	assert_eq(dried[0], 1, "avisando uma vez")
	tap.interact(player)
	assert_eq(player.survivor.backpack.water(), 4, "seca, não dá mais nada")
