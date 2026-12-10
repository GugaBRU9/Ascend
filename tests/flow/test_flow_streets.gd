extends StoryCase
## As cenas 6 e 7 até a rua de casa, montadas como no jogo: o de perna torta que fica para
## trás, o pé de cabra devolvido, a escolha do ônibus (o alarme e o seguir), a mulher de
## avental com os dois golpes, a buzina que puxa o bando e o homem do carro capotado.

const AVENUE: PackedScene = preload("res://src/places/avenida.tscn")
const BACK_STREETS: PackedScene = preload("res://src/places/ruas_de_tras.tscn")
const BUS_CENTER := Vector2(78.0, 11.0)
## A cena depois da mulher de avental (a espera de cada fala somada), com folga.
const AFTER_APRON_FRAMES: int = 560
## A abertura da avenida e a Lia olhando o ferimento, com folga.
const WOUND_LOOK_FRAMES: int = 540


func test_the_lame_one_is_left_behind_at_the_end_of_the_street() -> void:
	var level := _avenue(true)
	await frames(2)
	var before := level.enemies.alive_count()
	(level.piece("Janela") as TriggerZone).entered.emit(level.player)
	assert_eq(level.enemies.alive_count(), before + 1, "um infectado cai da janela")
	assert_eq(Story.objective.id, &"correr_ate_a_avenida", "o objetivo é correr")
	level.player.global_position = Vector2(40.0, 11.0) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	(level.piece("FimDaRua") as TriggerZone).entered.emit(level.player)
	assert_eq(level.enemies.alive_count(), before, "longe, ele fica para trás na multidão")
	assert_eq(Story.objective.id, &"chegar_em_casa", "o objetivo volta a ser chegar em casa")
	await frames(30)
	assert_true((level.piece("HomemDeTerno") as Npc).visible, "o homem de terno corre junto")


func test_caio_gives_the_crowbar_back_at_the_corner() -> void:
	var level := _avenue(false)
	await frames(2)
	assert_false(level.player.combat_enabled, "sem o pé de cabra, o ataque não sai")
	var refused: Array[int] = [0]
	level.player.attack_refused.connect(func() -> void: refused[0] += 1)
	await tap(InputScheme.ATTACK)
	assert_eq(refused[0], 1, "apertar o ataque avisa que ele não sai")
	(level.piece("Esquina") as TriggerZone).entered.emit(level.player)
	assert_true(level.player.combat_enabled, "o Caio devolve numa esquina")
	assert_true(Story.state.has_flag(&"pe_de_cabra_devolvido"), "e a história marca isso")


func test_without_an_injury_behind_the_wall_nothing_locks() -> void:
	_party_flags()
	Story.state.set_flag(Crowbar.FLAG)
	var level := open_level(AVENUE)
	await frames(WOUND_LOOK_FRAMES)
	assert_true(level.cutscene.has_control(), "sem ferimento, a cena segue")
	assert_true(Story.state.has_flag(&"tratou_o_ferimento"), "e o curativo fica para trás")
	assert_eq(Story.objective.id, &"chegar_em_casa", "o objetivo é chegar em casa")


func test_behind_the_wall_the_wound_is_treated_from_the_backpack() -> void:
	_party_flags()
	Story.state.set_flag(Crowbar.FLAG)
	var level := open_level(AVENUE)
	level.player.survivor.injuries.add(Injury.Kind.CUT)
	var talk := await play(level, WOUND_LOOK_FRAMES)
	assert_true(talk.has("Lia: Deixa eu ver isso."), "a Lia olha o ferimento numa conversa")
	assert_false(level.cutscene.has_control(), "o ferimento dói: a cena para")
	assert_eq(Story.objective.id, &"tratar_o_ferimento", "o objetivo é tratar")
	assert_true(Story.objective.text.contains("[Tab]"), "mostrando o botão da mochila")
	var backpack := level.player.survivor.backpack
	assert_eq(backpack.count_of(&"gaze"), 1, "a Lia pôs a gaze na mochila")
	assert_eq(backpack.count_of(&"atadura"), 1, "e a atadura")
	await frames(60)
	assert_false(level.cutscene.has_control(), "enquanto não trata, o caminho espera")
	var group := level.party.survivors()
	var used := ItemUse.apply(ItemCatalog.find(&"gaze"), backpack, level.player.survivor, group)
	assert_eq(used.effect, ItemUse.Effect.TREAT, "usar a gaze em si mesmo trata o corte")
	await play(level, 30)
	assert_false(level.player.survivor.injuries.has(Injury.Kind.CUT), "o corte foi tratado")
	assert_true(level.cutscene.has_control(), "só então o caminho segue")
	assert_true(Story.state.has_flag(&"tratou_o_ferimento"), "a história marca isso")
	assert_eq(Story.objective.id, &"chegar_em_casa", "e o objetivo volta a ser chegar em casa")


func test_wound_care_gives_only_what_is_missing() -> void:
	var player := Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	var lia := Survivor.new(&"lia", "Lia", HealthModel.new(100.0))
	player.injuries.add(Injury.Kind.STRAINED_BACK)
	assert_eq(WoundCare.injury_to_treat(player), Injury.Kind.STRAINED_BACK, "as costas")
	assert_eq(WoundCare.injury_to_treat(lia), -1, "sem ferimento, nada")
	assert_eq(WoundCare.injury_to_treat(null), -1, "sem ficha, nada")
	var group: Array[Survivor] = [player, lia]
	var missing := WoundCare.missing_supplies(Injury.Kind.STRAINED_BACK, group)
	assert_eq(missing, PackedStringArray(["analgesico"]), "falta o analgésico")
	lia.backpack.add(ItemCatalog.find(&"anti_inflamatorio"), 1)
	assert_true(
		WoundCare.missing_supplies(Injury.Kind.STRAINED_BACK, group).is_empty(),
		"o anti-inflamatório da Lia também serve"
	)
	assert_eq(WoundCare.hand_over(missing, player, lia), 1, "entregar põe o que falta")
	assert_eq(player.backpack.count_of(&"analgesico"), 1, "na mochila dele")
	assert_eq(WoundCare.hand_over(PackedStringArray(["nao_existe"]), player, lia), 0, "id ruim")


func test_the_car_alarm_frees_the_bus() -> void:
	var level := _avenue(true)
	await frames(2)
	var trust := Story.state.trust_of(&"caio")
	var alarm := level.piece("CarroComAlarme") as NoiseSource
	assert_false(alarm.interactable.enabled, "o alarme só vale depois da escolha")
	(level.piece("PertoDoOnibus") as TriggerZone).entered.emit(level.player)
	await frames(80)
	assert_true(level.dialogue_box.is_open(), "o Caio puxa a conversa do ônibus")
	await finish_dialogue(level, 0)
	assert_true(Story.state.has_flag(&"ajudar_onibus"), "escolheu ajudar")
	assert_true(alarm.interactable.enabled, "o alarme libera")
	assert_eq(Story.objective.id, &"disparar_o_alarme", "o objetivo é o alarme")
	# Longe de tudo, para o bando não vir atrás do protagonista.
	level.player.global_position = Vector2(42.0, 11.0) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	alarm.activate()
	for _second: int in 20:
		if Story.state.has_flag(&"ajudou_onibus"):
			break
		await frames(60)
	assert_true(Story.state.has_flag(&"ajudou_onibus"), "o alarme tira o bando do ônibus")
	assert_eq(level.bus_crowd().count_near(BUS_CENTER, 8.0), 0, "ninguém mais em volta dele")
	assert_true(Story.state.trust_of(&"caio") > trust, "a confiança do Caio sobe")
	assert_true(Story.state.has_flag(&"passageiro_do_onibus_vivo"), "um passageiro pode voltar")
	assert_true(Story.state.has_flag(&"marco_onibus"), "a escolha é um marco")


func test_following_past_the_bus_silences_caio() -> void:
	var level := _avenue(true)
	await frames(2)
	var trust := Story.state.trust_of(&"caio")
	(level.piece("PertoDoOnibus") as TriggerZone).entered.emit(level.player)
	await frames(80)
	await finish_dialogue(level, 1)
	assert_true(Story.state.has_flag(&"seguiu_onibus"), "escolheu seguir")
	assert_true(Story.state.trust_of(&"caio") < trust, "a confiança do Caio cai")
	assert_true(Story.state.has_flag(&"marco_onibus"), "a escolha é um marco")
	assert_false(
		(level.piece("CarroComAlarme") as NoiseSource).interactable.enabled, "o alarme fica"
	)
	assert_eq(level.call("_companion_dialogue", &"caio"), "caio_calado", "o Caio fica calado")


func test_the_apron_woman_needs_a_second_hit() -> void:
	Story.state.set_flag(&"marco_onibus")
	var level := _avenue(true)
	await frames(2)
	(level.piece("Avental") as TriggerZone).entered.emit(level.player)
	var apron: Infected = level.apron()
	assert_true(apron != null, "ela sai de trás de um carro")
	assert_eq(Story.objective.id, &"defender_a_lia", "o objetivo é defender a Lia")
	assert_false(level.party.member(&"lia").fights, "a luta é só do protagonista")
	var evolution := level.player.evolution
	var before := evolution.level * 100000 + evolution.xp
	var hit := enemy_hit(20.0, level.player.position_m())
	apron.take_hit(hit)
	assert_true(apron.brain.is_downed(), "o primeiro golpe só derruba: ela cai")
	assert_false(apron.brain.is_dead(), "e tenta levantar")
	apron.take_hit(enemy_hit(20.0, level.player.position_m()))
	assert_true(apron.brain.is_dead(), "o segundo golpe termina")
	assert_eq(
		evolution.level * 100000 + evolution.xp,
		before,
		"antes da mancha despertar, matar não dá experiência"
	)
	await play(level, AFTER_APRON_FRAMES)
	assert_true(Story.state.has_flag(&"marco_mulher_de_avental"), "a luta é um marco")
	assert_true(level.party.member(&"lia").fights, "os companheiros voltam a lutar")
	assert_true(level.party.member(&"caio").is_guiding(), "o Caio leva para as ruas de trás")
	assert_true((level.piece("RuasDeTras") as Exit).is_open(), "e a saída libera")
	assert_eq(Story.objective.id, &"seguir_o_caio", "o objetivo é seguir o Caio")


func test_the_horn_pulls_the_pack_away() -> void:
	_party_flags()
	var level := open_level(BACK_STREETS)
	await frames(2)
	var horn := (level.piece("Buzina") as Node2D).global_position / GameConfig.PX_PER_M
	var found: Array[Infected] = []
	level.enemies.infected_near(horn, 8.0, found)
	assert_eq(found.size(), 0, "o bando começa longe da buzina")
	var talk := await play(level, 60 * 10)
	found.clear()
	level.enemies.infected_near(horn, 8.0, found)
	assert_true(found.size() >= 3, "depois da buzina, o bando corre para lá")
	assert_eq(Story.objective.id, &"chegar_em_casa_sem_barulho", "o objetivo é ir sem barulho")
	assert_true(talk.has("Caio: " + level.HORN_LINE), "o Caio explica a buzina numa conversa")
	level.queue_free()
	await frames(2)
	var again := open_level(BACK_STREETS)
	talk = await play(again, 60 * 6)
	assert_false(talk.has("Caio: " + again.HORN_LINE), "na volta, a buzina toca sem conversa")


func test_the_big_pack_holds_the_crouch_hint_until_crouching() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(2)
	assert_eq(level.big_pack().alive(), 8, "um bando grande parado na rua")
	(level.piece("Bando") as TriggerZone).entered.emit(level.player)
	assert_true(level.dialogue_box.is_open(), "o Caio explica o bando numa conversa")
	await finish_dialogue(level)
	(level.piece("Bando") as TriggerZone).entered.emit(level.player)
	assert_false(level.dialogue_box.is_open(), "voltar à zona não repete a conversa")
	var hint := level.hud.hint()
	assert_true(hint.text().contains("agachar"), "a dica de agachar aparece")
	assert_true(hint.text().contains("andar"), "com a de andar devagar")
	assert_true(hint.text().contains("["), "e os botões")
	assert_eq(Story.objective.id, &"passar_pelo_bando", "o objetivo é passar sem ser ouvido")
	var caio := level.party.member(&"caio")
	assert_eq(caio.guide_point(), level.PACK_STOP, "o Caio espera antes do bando")
	await play(level, 60 * 5)
	assert_eq(level.hud.hint().text(), hint.text(), "a dica fica na tela até agachar")
	assert_eq(caio.guide_point(), level.PACK_STOP, "e o Caio continua esperando")
	await tap(InputScheme.CROUCH)
	await frames(2)
	assert_true(level.player.is_crouching(), "agachou")
	assert_false(hint.text().contains("agachar"), "agachado, a dica sai")
	assert_true(hint.text().contains("mapa"), "e volta a do mapa, que ainda não foi aberto")
	assert_eq(caio.guide_point(), level.SHELTER, "e o Caio vai pela margem até o canto seguro")
	await tap(InputScheme.CROUCH)


func test_the_horn_leaves_the_big_pack_in_place() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(60 * 10)
	var near: Array[Infected] = []
	level.enemies.infected_near(Vector2(41.0, 12.4), 9.0, near)
	assert_true(near.size() >= 6, "a buzina não tira o bando grande da rua")


func test_the_shelter_sends_caio_to_the_home_corner() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(2)
	(level.piece("Abrigo") as TriggerZone).entered.emit(level.player)
	assert_eq(Story.objective.id, &"chegar_em_casa_sem_barulho", "depois do bando, a casa")
	var caio := level.party.member(&"caio")
	assert_eq(caio.guide_point(), level.SHELTER, "o Caio para no canto seguro")
	await play(level, 60 * 6)
	assert_eq(caio.guide_point(), level.HOME_CORNER, "e depois segue para a esquina de casa")


func test_the_map_is_taught_with_the_way_home() -> void:
	_party_flags()
	var level := open_level(BACK_STREETS)
	await frames(60 * 4)
	assert_eq(Story.objective.id, &"chegar_em_casa_sem_barulho", "o objetivo é a casa")
	var hint := level.hud.hint()
	assert_true(hint.text().contains("mapa"), "a dica do mapa aparece com o objetivo da casa")
	assert_true(hint.text().contains("["), "com o botão")
	assert_true(level.place_map().has_objective, "e a casa está marcada no mapa")
	var menu := level.menus.character
	assert_true(menu.open_tab(CharacterMenu.Tab.MAP), "o mapa abre")
	await frames(2)
	menu.close_menu()
	await frames(2)
	assert_eq(hint.text(), "", "aberto o mapa, a dica sai")


func test_clearing_the_overturned_car_frees_the_man() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(2)
	assert_eq(level.car_crowd().alive(), 3, "três infectados rodeiam o carro")
	for infected: Infected in level.car_crowd().members():
		infected.take_damage(1000.0)
	await play(level, 60 * 5)
	assert_true(Story.state.has_flag(&"ajudou_homem_do_carro"), "o homem sai do carro")
	assert_eq(level.player.survivor.backpack.count_of(&"lanterna"), 1, "e dá uma lanterna")
	assert_true(Story.state.has_flag(&"marco_homem_do_carro"), "a escolha é um marco")


func test_near_the_car_the_choice_becomes_the_objective() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(2)
	(level.piece("PertoDoCarro") as TriggerZone).entered.emit(level.player)
	var talk := await read_dialogue(level)
	assert_eq(talk.size(), 2, "o homem pede ajuda e o Caio comenta, numa conversa só")
	assert_true(talk[0].begins_with("Homem no carro: "), "quem pede ajuda é o homem")
	assert_eq(Story.objective.id, &"tirar_o_homem_do_carro", "perto do carro, a escolha")
	assert_true(Story.objective.text.contains("deixe ele"), "dizendo que seguir é deixá-lo")
	assert_false(level.party.member(&"caio").is_guiding(), "e o Caio para de puxar")
	(level.piece("Esquina") as TriggerZone).entered.emit(level.player)
	assert_eq(Story.objective.id, &"chegar_em_casa_sem_barulho", "decidido, volta a ser a casa")


func test_leaving_the_man_behind() -> void:
	_party_flags()
	Story.state.set_flag(&"marco_ruas_de_tras")
	var level := open_level(BACK_STREETS)
	await frames(2)
	var trust := Story.state.trust_of(&"caio")
	(level.piece("Esquina") as TriggerZone).entered.emit(level.player)
	assert_true(Story.state.has_flag(&"deixou_homem_do_carro"), "virar a esquina é seguir")
	assert_true(Story.state.trust_of(&"caio") < trust, "o Caio não reconhece o amigo")
	await frames(60 * 5)
	assert_eq(level.player.survivor.backpack.count_of(&"lanterna"), 0, "sem lanterna")


# A avenida depois da abertura, com o Caio e a Lia; `crowbar` diz se o protagonista pegou o
# pé de cabra no estacionamento (sem ele, é um save antigo em que o Caio ficou com ele).
func _avenue(crowbar: bool) -> GameLevel:
	_party_flags()
	Story.state.set_flag(&"marco_chegou_a_avenida")
	if crowbar:
		Story.state.set_flag(Crowbar.FLAG)
	return open_level(AVENUE)


func _party_flags() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
