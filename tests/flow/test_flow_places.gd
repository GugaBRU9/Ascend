extends FlowCase
## Os lugares das cenas 1 e 2 do prólogo, montados como no jogo: a abertura no escuro, o
## café da manhã que libera a porta, a troca de lugar que leva o grupo como está, a
## conversa com a Dona Zélia, o ônibus que chega ao ponto e a torneira que seca.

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


func test_the_apartment_opens_in_the_dark_and_hands_over_control() -> void:
	Session.start_new(0, false)
	var level := open_level(APARTMENT)
	await frames(1)
	assert_vector_almost(
		position_m(level.player), Vector2(2.6, 1.6), "acorda ao lado da cama", 0.05
	)
	assert_true(level.cutscene.is_covered(), "a tela começa no escuro")
	assert_false(level.cutscene.has_control(), "sem controle durante a abertura")
	assert_eq(level.cutscene.title_text(), "Dia 0, quarta-feira, 6h40", "com a data")
	assert_eq(Story.objective.id, &"cafe_da_manha", "o objetivo é o café da manhã")
	var saved := Session.store.read(0, PackedStringArray())
	assert_true(saved != null, "a partida nova salva logo ao começar (RF11.2)")
	if saved != null:
		assert_eq(saved.level_id, &"apartamento", "no apartamento")
		assert_eq(saved.objective.get("id"), "cafe_da_manha", "e já com o objetivo")
	await frames(OPENING_FRAMES)
	assert_false(level.cutscene.is_covered(), "a tela clareia")
	assert_true(level.cutscene.has_control(), "e o controle volta")
	assert_eq(level.cutscene.title_text(), "", "o letreiro some")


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


func test_breakfast_and_the_coffee_unlock_the_door() -> void:
	Session.start_new(0, false)
	var level := open_level(APARTMENT)
	await frames(1)
	var door := level.piece("PortaDeSaida") as Exit
	assert_false(door.is_open(), "de barriga vazia, a porta não leva a lugar nenhum")
	# Trancada, interagir só faz o protagonista comentar: nada de trocar de lugar.
	door.interact(level.player)
	Story.state.set_flag(&"tentou_cafe")
	assert_false(door.is_open(), "só tentar o café não basta")
	assert_eq(Story.objective.id, &"cafe_da_manha", "o objetivo continua")
	Story.state.set_flag(ItemActions.ATE_FLAG)
	assert_true(door.is_open(), "comeu e tentou o café: a porta libera")
	assert_eq(Story.objective.id, &"ir_para_faculdade", "o objetivo vira ir para a faculdade")
	assert_true(Story.objective.has_target, "com a seta até a porta")
	var saved := Session.store.read(0, PackedStringArray())
	assert_true(saved != null and saved.objective.get("id") == "ir_para_faculdade", "e salva")


func test_the_tutorial_objective_guides_each_step() -> void:
	Session.start_new(0, false)
	var level := open_level(APARTMENT)
	await frames(1)
	var door := level.piece("PortaDeSaida") as Exit
	var backpack := level.player.survivor.backpack
	assert_true(Story.objective.text.contains("geladeira"), "primeiro: pegar comida")
	assert_true(Story.objective.has_target, "com a seta até a geladeira")
	(level.get_node("Pontos/Geladeira") as SupplyCache).interact(level.player)
	assert_eq(Story.objective.id, &"cafe_da_manha", "abrir a geladeira ainda não pega nada")
	level.menus.storage.take_all()
	level.menus.storage.close_menu()
	assert_eq(Story.objective.id, &"cafe_cozinhar", "com ingredientes: cozinhar")
	assert_true(Story.objective.text.contains("fogão"), "no fogão")
	backpack.remove_item(&"ovo", 2)
	backpack.add(ItemCatalog.find(&"ovos_mexidos"))
	assert_eq(Story.objective.id, &"cafe_comer", "com um prato pronto: comer pela mochila")
	backpack.remove_item(&"ovos_mexidos")
	Story.state.set_flag(ItemActions.ATE_FLAG)
	assert_eq(Story.objective.id, &"cafe_fazer_cafe", "comeu: falta o café")
	assert_true(Story.objective.text.contains("pote de café"), "e diz como")
	assert_eq(
		door.locked_comment,
		"Sem café eu não funciono. Cadê o pote?",
		"a porta trancada não diz mais barriga vazia para quem já comeu"
	)
	Story.state.set_flag(&"tentou_cafe")
	assert_eq(Story.objective.id, &"ir_para_faculdade", "com o café tentado, a porta libera")


func test_breakfast_steps_in_any_order() -> void:
	var step := func(ate: bool, coffee: bool, food: bool, dish: bool) -> int:
		return APARTMENT_SCRIPT.breakfast_step(ate, coffee, food, dish)
	assert_eq(step.call(false, false, false, false), APARTMENT_SCRIPT.Step.GET_FOOD, "começo")
	assert_eq(step.call(false, false, true, false), APARTMENT_SCRIPT.Step.COOK, "com ingredientes")
	assert_eq(step.call(false, false, true, true), APARTMENT_SCRIPT.Step.EAT, "com prato pronto")
	assert_eq(step.call(true, false, false, false), APARTMENT_SCRIPT.Step.COFFEE, "comeu: café")
	assert_eq(step.call(false, true, true, false), APARTMENT_SCRIPT.Step.COOK, "o café antes vale")
	assert_eq(step.call(true, true, false, false), APARTMENT_SCRIPT.Step.DONE, "as duas: fim")


func test_the_fridge_is_a_storage_to_take_and_put_back() -> void:
	var level := open_level(APARTMENT)
	await frames(1)
	var fridge := level.get_node("Pontos/Geladeira") as SupplyCache
	var menu := level.menus.storage
	var backpack := level.player.survivor.backpack
	fridge.interact(level.player)
	assert_true(menu.is_open(), "abrir a geladeira mostra a tela do armazém")
	assert_eq(menu.title_text(), "Geladeira", "com o nome dela")
	assert_eq(fridge.storage().count_of(&"ovo"), 2, "os ovos estão lá dentro")
	assert_eq(backpack.count_of(&"ovo"), 0, "e não na mochila, ainda")
	assert_true(Story.state.has_flag(&"geladeira_vazia"), "o estoque inicial entra uma vez só")
	assert_eq(menu.take_all(), 4, "pegar tudo: dois ovos, manteiga e leite")
	assert_eq(backpack.count_of(&"ovo"), 2, "dois ovos na mochila")
	assert_eq(backpack.count_of(&"leite"), 1, "e o leite")
	assert_true(fridge.storage().is_empty(), "a geladeira fica vazia")
	assert_true(menu.feedback_text().begins_with("Pegou:"), "a tela diz o que pegou")
	var milk_slot := _slot_of(backpack, &"leite")
	assert_eq(menu.store(milk_slot), 1, "guardar o leite de volta")
	assert_eq(backpack.count_of(&"leite"), 0, "ele sai da mochila")
	assert_eq(fridge.storage().count_of(&"leite"), 1, "e volta para a geladeira")
	assert_true(menu.feedback_text().begins_with("Guardou:"), "a tela diz o que guardou")
	menu.close_menu()
	fridge.interact(level.player)
	assert_eq(fridge.storage().count_of(&"ovo"), 0, "abrir de novo não cria mais ovos")
	assert_eq(fridge.storage().count_of(&"leite"), 1, "só tem o que foi guardado")
	menu.close_menu()
	# Voltar ao apartamento (outra cena, a mesma história): o que foi guardado continua lá,
	# e a geladeira da tarde, que é empurrável, é o mesmo armazém.
	level.queue_free()
	await frames(1)
	var again := open_level(APARTMENT)
	await frames(1)
	var same_fridge := again.get_node("Pontos/Geladeira") as SupplyCache
	assert_eq(same_fridge.storage().count_of(&"leite"), 1, "o leite continua guardado")
	again.queue_free()
	await frames(1)
	var afternoon := open_level(AFTERNOON_HOME)
	await frames(1)
	var pushable_fridge := afternoon.get_node("Moveis/Geladeira/Armazem") as SupplyCache
	assert_eq(pushable_fridge.storage().count_of(&"leite"), 1, "e de tarde também")
	assert_eq(pushable_fridge.storage().count_of(&"ovo"), 0, "sem estoque novo")


func test_the_storage_screen_moves_stacks_with_the_controls() -> void:
	var level := open_level(APARTMENT)
	await frames(1)
	var cupboard := level.get_node("Pontos/Armario") as SupplyCache
	var menu := level.menus.storage
	var backpack := level.player.survivor.backpack
	cupboard.interact(level.player)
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
	var pan_slot := _slot_of(backpack, &"panela")
	menu.call("_activate", StringName(StorageMenu.BACKPACK_PREFIX + str(pan_slot)))
	var box := cupboard.storage()
	var stored_slot := _slot_of(box, &"panela")
	assert_true(stored_slot >= 0, "confirmar numa linha da mochila guarda")
	assert_eq(box.stack_at(stored_slot).water_left, 2, "a panela guarda a água que tinha")
	backpack.add(water_pan, Backpack.SLOTS, 0)
	assert_eq(menu.take(_slot_of(box, &"panela")), 0, "com a mochila cheia, nada vem")
	assert_eq(menu.feedback_text(), StorageMenu.FULL_BACKPACK, "e a tela avisa")
	assert_eq(_slot_of(box, &"panela"), stored_slot, "a panela fica no armário")
	await frames(2)
	await tap(MenuInput.BACK)
	await frames(2)
	assert_false(menu.is_open(), "voltar fecha a tela")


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
	await frames(int((2.5 + 3.0) * 60.0) + 10)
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
