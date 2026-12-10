extends StoryCase
## As cenas 10 e 11: contra o fluxo, a porta do 202, a geladeira, a cura com o que sobrou,
## a conversa do Caio, o cerco, o surto contra a Dona Zélia, a escada e o terraço até a
## mancha abrir a tela de evolução.

const STREET: PackedScene = preload("res://src/places/rua_de_casa_cerco.tscn")
const HALL: PackedScene = preload("res://src/places/predio_cerco.tscn")
const HOME: PackedScene = preload("res://src/places/apartamento_cerco.tscn")
const SURGE_HALL: PackedScene = preload("res://src/places/predio_surto.tscn")
const ROOF: PackedScene = preload("res://src/places/terraco.tscn")
const HOME_SCRIPT: GDScript = preload("res://src/places/apartamento_cerco.gd")
## O cerco sem controle: cinco falas na janela e o escuro, com folga.
const SIEGE_FRAMES: int = 60 * 18
## O limite para a Dona Zélia vir, agarrar o braço e virar (parte em câmera lenta).
const GRAB_FRAMES: int = 60 * 9
## O anoitecer e o braço, com folga.
const NIGHT_FRAMES: int = 60 * 20
const ARM_FRAMES: int = 60 * 15
## As três falas da extração, com folga.
const EXTRACT_FRAMES: int = 60 * 10
## A saída do terraço: as falas da madrugada, o escuro e o letreiro, com folga.
const EXIT_FRAMES: int = 60 * 16


func test_against_the_flow_to_the_open_gate() -> void:
	_party_flags()
	var level := open_level(STREET)
	await frames(2)
	assert_true(level.flow().alive() >= 6, "a rua já está cheia deles")
	assert_eq(Story.objective.id, &"voltar_para_casa", "o objetivo é voltar")
	var gate := level.piece("Portao") as Exit
	assert_eq(gate.target_place, &"predio_cerco", "o portão aberto leva à escada")
	assert_true(gate.is_open(), "alguém saiu e não fechou")
	var before: int = level.flow().size()
	await play(level, 60 * 3)
	assert_true(level.flow().size() > before, "o fluxo não para")
	assert_true((level.piece("Tiros") as NoiseSource).is_active(), "puxados pelos tiros")


func test_the_202_door_says_no() -> void:
	_party_flags()
	var level := open_level(HALL)
	await frames(2)
	assert_eq((level.piece("Porta202") as PointOfInterest).comment, "Não.", "não")
	var door := level.piece("PortaDoApartamento") as Exit
	assert_eq(door.target_place, &"apartamento_cerco", "a porta de casa")


func test_fridge_healing_talk_and_siege() -> void:
	_party_flags()
	var level := open_level(HOME)
	await frames(2)
	var caio := level.party.member(&"caio")
	caio.survivor.injuries.add(Injury.Kind.SCRATCH)
	var pack := level.player.survivor.backpack
	pack.add(ItemCatalog.find(&"soro"))
	pack.add(ItemCatalog.find(&"atadura"))
	assert_eq(level.stage(), HOME_SCRIPT.Stage.BARRICADE, "primeiro a geladeira")
	var fridge := level.piece("Geladeira") as PushableFurniture
	var barricade: Barricade = level.barricade()
	fridge.global_position = barricade.global_position + Vector2(48.0, 0.0)
	fridge.moved.emit()
	assert_eq(level.stage(), HOME_SCRIPT.Stage.HEAL, "a geladeira na porta, a cura")
	assert_eq(Story.objective.id, &"tratar_o_grupo", "o objetivo é tratar o grupo")
	var used := ItemUse.apply(
		ItemCatalog.find(&"soro"), pack, caio.survivor, level.party.survivors()
	)
	assert_eq(used.effect, ItemUse.Effect.TREAT, "soro e atadura no arranhão do Caio")
	await frames(60 * 2)
	assert_true(Story.state.has_flag(&"marco_curativos"), "tratado o que dava")
	assert_true(level.dialogue_box.is_open(), '"Fala logo. Que eu vou virar."')
	await finish_dialogue(level, 1)
	assert_true(Story.state.chose(&"caio_virar", &"tosse"), "a escolha fica na história")
	assert_true(Story.state.has_flag(&"plano_do_terraco"), "a Lia propõe o terraço")
	await play(level, SIEGE_FRAMES)
	assert_true(Story.state.has_flag(&"marco_cerco"), "o portão cede")
	var door := level.piece("PortaDeSaida") as Exit
	assert_true(door.is_open(), "a porta abre")
	assert_eq(door.target_place, &"predio_surto", "para o corredor")
	assert_true(level.cutscene.has_control(), "e o controle volta")


func test_without_medicine_the_wound_stays() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_geladeira")
	var level := open_level(HOME)
	level.player.survivor.injuries.add(Injury.Kind.STRAINED_BACK)
	await frames(2)
	assert_eq(level.stage(), HOME_SCRIPT.Stage.TALK, "sem remédio, a cura passa direto")
	assert_true(level.player.survivor.injuries.has(Injury.Kind.STRAINED_BACK), "o ferimento fica")
	await frames(90)
	assert_true(level.dialogue_box.is_open(), "e a conversa vem")


func test_the_surge_against_zelia_and_the_stairs() -> void:
	_party_flags()
	var level := open_level(SURGE_HALL)
	await frames(2)
	assert_false(level.player.combat_enabled, "ainda é a Dona Zélia")
	(level.piece("PertoDaZelia") as TriggerZone).entered.emit(level.player)
	var turned := func() -> bool: return level.zelia() != null
	var grab := await play_until(level, turned, GRAB_FRAMES)
	assert_true(grab.has("Você: Dessa vez eu não hesito."), "o calor sobe, numa conversa")
	assert_true(Story.state.has_flag(&"surto"), "ela agarra o braço em cima da mancha")
	assert_almost(Engine.time_scale, Surge.WORLD_SCALE, "a tela em câmera lenta", 0.001)
	assert_true(level.player.surge_scale > 2.0, "o protagonista mais rápido do que nunca")
	assert_true(level.player.combat_enabled, "desta vez o ataque funciona")
	var zelia: Infected = level.zelia()
	assert_true(zelia != null, "ela vira")
	zelia.take_damage(1000.0)
	await frames(2)
	assert_true(Story.state.has_flag(&"marco_surto"), "é um marco")
	assert_true(level.holding(), "segurar a escada")
	assert_eq(Story.objective.id, &"segurar_a_escada", "enquanto eles sobem")
	assert_false(level.party.member(&"caio").fights, "o Caio sobe, não luta")
	var exit := level.piece("EscadaDoTerraco") as Exit
	assert_false(exit.is_open(), "a escada do terraço espera")
	level.call("_on_held")
	assert_true(exit.is_open(), '"Vem!"')
	level.queue_free()
	await frames(2)
	assert_almost(Engine.time_scale, 1.0, "o surto acaba com a cena", 0.001)


func test_the_roof_views_bring_the_night() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_terraco")
	var level := open_level(ROOF)
	await frames(2)
	assert_eq(Story.objective.id, &"ver_a_cidade", "ver o tamanho do que aconteceu")
	assert_eq(Story.objective.text, "Olhe a cidade do parapeito: 0 de 8.", "com a conta")
	assert_true(Story.objective.has_target, "e a seta no próximo ponto")
	for view_name: String in [
		"PortaDeFerro", "Centro", "Mineirao", "Lagoa", "Ruas", "Oeste", "Sul"
	]:
		(level.piece(view_name) as PointOfInterest).examined.emit(level.player)
	assert_false(level.is_night(), "sem a Lia, ainda não escurece")
	assert_eq(Story.objective.text, "Fale com a Lia, no parapeito.", "o que falta é a Lia")
	level.talk("lia_terraco")
	await frames(2)
	await finish_dialogue(level)
	assert_true(level.is_night(), "visto tudo e ouvida a Lia, escurece")
	await play(level, NIGHT_FRAMES)
	assert_true(Story.state.has_flag(&"marco_anoitecer"), "é um marco")
	assert_true((level.piece("Braco") as Interactable).enabled, "só sobra o braço")
	assert_eq(Story.objective.id, &"olhar_o_braco", "o objetivo é o braço")


func test_the_stain_opens_the_evolution_screen() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_terraco")
	Story.state.set_flag(&"marco_anoitecer")
	var level := open_level(ROOF)
	await frames(2)
	(level.piece("Braco") as Interactable).interact(level.player)
	await play(level, ARM_FRAMES)
	assert_true(Story.state.has_flag(&"prologo_concluido"), "o prólogo acaba")
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	var menu := level.menus.character
	assert_true(menu.is_open(), "a tela de evolução abre pela primeira vez")
	assert_eq(menu.current_tab(), CharacterMenu.Tab.EVOLUTION, "na aba Evolução")
	assert_true(level.player.evolution.unspent() > 0, "com pontos para distribuir")
	menu.close_menu()
	await frames(2)
	assert_eq(Story.objective.id, &"extrair_o_fragmento", "a mancha puxa para o corpo")
	var pickup: ItemPickup = level.fragment_pickup()
	assert_true(pickup != null, "o primeiro fragmento está no chão, junto do corpo")
	assert_true(pickup.prompt().begins_with("Extrair Força I"), "com o botão de extrair")
	await frames(60 * 3)
	assert_true(asked.is_empty(), "sem extrair, o prólogo não acaba")
	level.items.collect(pickup, level.player)
	var fragment_id: StringName = level.first_fragment().item_id()
	assert_eq(level.player.survivor.backpack.count_of(fragment_id), 1, "o fragmento vai à mochila")
	await play(level, EXTRACT_FRAMES)
	assert_true(Story.state.has_flag(&"marco_primeiro_fragmento"), "a primeira extração é um marco")
	await play(level, EXIT_FRAMES)
	assert_eq(asked, [&"bairro", &"inicio"] as Array[StringName], "depois, o bairro aberto")


func test_loading_after_the_fragment_leaves_the_roof() -> void:
	_party_flags()
	for flag: StringName in [
		&"marco_terraco",
		&"marco_anoitecer",
		&"marco_fim_do_prologo",
		&"marco_primeiro_fragmento",
	]:
		Story.state.set_flag(flag)
	var level := open_level(ROOF)
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	await play(level, EXIT_FRAMES)
	assert_true(level.is_awake(), "um save antigo do fim do prólogo desperta a mancha")
	assert_eq(asked, [&"bairro", &"inicio"] as Array[StringName], "e sai do terraço")


func test_loading_after_the_arm_goes_back_to_the_body() -> void:
	_party_flags()
	for flag: StringName in [&"marco_terraco", &"marco_anoitecer", &"marco_fim_do_prologo"]:
		Story.state.set_flag(flag)
	var level := open_level(ROOF)
	await frames(2)
	assert_true(level.is_awake(), "a mancha já despertou")
	assert_true(level.fragment_pickup() != null, "o fragmento espera junto do corpo")
	assert_false((level.piece("Braco") as Interactable).enabled, "o braço não abre de novo")


func _party_flags() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	# Nesta altura do prólogo, ele já pegou o pé de cabra no estacionamento.
	Story.state.set_flag(Crowbar.FLAG)
