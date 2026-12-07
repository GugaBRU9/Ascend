extends FlowCase
## As cenas 3 a 5 do prólogo, montadas como no jogo: o Caio que entra no grupo e guia, a
## prova e o clarão, o resgate com as consequências de cada escolha, o primeiro infectado,
## a decisão do professor, o teto que cai, o estacionamento e a variante de quem saiu
## sozinho.

const INSTITUTE: PackedScene = preload("res://src/places/instituto.tscn")
const EXAM_ROOM: PackedScene = preload("res://src/places/sala_de_prova.tscn")
const COLLAPSE: PackedScene = preload("res://src/places/instituto_queda.tscn")
const PARKING: PackedScene = preload("res://src/places/estacionamento.tscn")
const COLLAPSE_SCRIPT: GDScript = preload("res://src/places/instituto_queda.gd")
const EXAM_SCRIPT: GDScript = preload("res://src/places/sala_de_prova.gd")
## O resgate inteiro (escurecer, o primeiro infectado, clarear), em passos, com folga.
const RESCUE_FRAMES: int = 420


func test_caio_joins_after_the_coffee_and_guides_to_the_stairs() -> void:
	# Sem a abertura (o marco dela já passou), para o controle estar com o jogador.
	Story.state.set_flag(&"marco_chegou_ao_instituto")
	var level := _open(INSTITUTE)
	await frames(1)
	assert_eq(level.party.members().size(), 0, "o Caio ainda é uma pessoa na porta")
	var stairs := level.piece("SubirEscada") as Exit
	assert_false(stairs.is_open(), "a escada espera a conversa")
	(level.get_node("Pontos/Caio") as Npc).talked.emit(level.player)
	assert_true(level.dialogue_box.is_open(), "falar com ele abre a conversa dos cafés")
	await _finish_dialogue(level, 0)
	var caio := level.party.member(&"caio")
	assert_true(caio != null, "depois da conversa, ele entra no grupo")
	assert_true(Story.state.has_flag(&"grupo_caio"), "e a história marca isso")
	assert_true(caio.is_guiding(), "e passa a guiar")
	assert_true(stairs.is_open(), "a escada libera")
	assert_true(level.get_node_or_null("Pontos/Caio") == null, "a pessoa da porta sai de cena")
	assert_true(Story.state.chose(&"caio_cafe", &"te_amo"), "a escolha fica na história")
	level.player.global_position = Vector2(2.0, 16.5) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	await frames(40)
	assert_true(level.guide_call().calls() >= 1, "longe do caminho, o guia chama")


func test_sitting_sends_lia_away_and_the_exam_turns() -> void:
	Story.state.set_flag(&"grupo_caio")
	var level := _open(EXAM_ROOM)
	await frames(1)
	var caio := level.party.member(&"caio")
	assert_true(caio != null and caio.is_guiding(), "o Caio vai para a carteira dele")
	var desk := level.piece("MinhaCarteira") as Interactable
	desk.interact(level.player)
	assert_false(level.cutscene.has_control(), "sentar tira o controle por um instante")
	await frames(420)
	var lia := level.piece("Lia") as Npc
	assert_false(lia.visible, "a Lia sai para buscar a segunda via")
	assert_true(level.cutscene.has_control(), "o controle volta")
	assert_eq(level.step(), EXAM_SCRIPT.Step.TURN, "a prova está virada para baixo")
	assert_true((level.piece("Porta") as Exit).locked, "e a porta da sala fecha")
	desk.interact(level.player)
	assert_eq(level.step(), EXAM_SCRIPT.Step.ANSWER, "virar mostra a questão; falta responder")
	assert_eq(desk.prompt, "Responder", "com o aviso certo")


func test_rescuing_the_professor_without_the_crowbar_hurts_the_back() -> void:
	var level := await _collapse()
	await level.rescue_now(COLLAPSE_SCRIPT.Rescue.ABEL)
	await frames(2)
	assert_true(
		level.player.survivor.injuries.has(Injury.Kind.STRAINED_BACK),
		"erguer a viga na força distende as costas"
	)
	var caio := level.party.member(&"caio")
	assert_eq(caio.survivor.injuries.count(), 0, "o Caio, com o pé de cabra, sai ileso")
	assert_true(level.party.member(&"lia") != null, "a Lia entra no grupo")
	assert_true((level.piece("Abel") as Npc).is_following(), "o professor vai apoiado")
	assert_true(Story.state.has_flag(&"marco_resgate"), "o resgate é um marco")
	assert_true(level.piece("Renan") == null, "o Renan virou o primeiro infectado")
	assert_true(level.enemies.alive_count() >= 4, "e a escada principal está tomada")
	assert_eq(Story.objective.id, &"fugir_pela_escada_de_incendio", "o objetivo é fugir")


func test_keeping_the_crowbar_at_the_lab_door_hurts_caio_and_wins_lia() -> void:
	var level := await _collapse()
	(level.piece("PeDeCabra") as Interactable).interact(level.player)
	assert_true(Story.state.has_flag(&"pegou_pe_de_cabra"), "o pé de cabra foi pego")
	var before := Story.state.trust_of(&"lia")
	(level.piece("PortaDoLab") as Interactable).interact(level.player)
	assert_true(level.dialogue_box.is_open(), "com o pé de cabra, a escolha de quem fica com ele")
	await _finish_dialogue(level, 0)
	await frames(RESCUE_FRAMES)
	assert_eq(level.rescue(), COLLAPSE_SCRIPT.Rescue.LIA, "o protagonista abriu a porta")
	assert_eq(level.player.survivor.injuries.count(), 0, "com o pé de cabra, sem se machucar")
	var caio := level.party.member(&"caio")
	assert_true(
		caio.survivor.injuries.has(Injury.Kind.STRAINED_BACK), "o Caio ergueu a viga na força"
	)
	assert_true(Story.state.trust_of(&"lia") > before, "a Lia confia em quem abriu a porta dela")


func test_the_professor_stays_at_the_fire_door() -> void:
	var level := await _collapse()
	await level.rescue_now(COLLAPSE_SCRIPT.Rescue.ABEL)
	var exit := level.piece("EscadaDeIncendio") as Exit
	assert_false(exit.is_open(), "antes da decisão, a escada de incêndio espera")
	level.player.global_position = Vector2(27.4, 12.2) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	await frames(240)
	assert_true(level.dialogue_box.is_open(), "na porta, o professor fala")
	await _finish_dialogue(level, -1)
	await frames(2)
	assert_true(exit.is_open(), "a escada de incêndio libera")
	var abel := level.piece("Abel") as Npc
	assert_false(abel.is_following(), "o professor fica")
	assert_eq(abel.comment, "Faz a conta.", "e repete isso se o puxarem")
	assert_true((level.piece("OlharParaTras") as Interactable).enabled, "dá para olhar para trás")
	assert_true(Story.state.has_flag(&"marco_professor_ficou"), "a decisão é um marco")


func test_falling_debris_hits_unless_dodged() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var debris := FallingDebris.new()
	debris.player = player
	debris.position = Vector2(5.0, 5.0) * GameConfig.PX_PER_M
	world.add_child(debris)
	var full := player.health.current
	debris.drop()
	assert_true(debris.is_falling(), "a sombra aparece antes")
	await frames(int(debris.warn_time * 60.0) + 4)
	assert_true(debris.has_fallen(), "o pedaço cai")
	assert_true(player.health.current < full, "e quem ficou embaixo leva o golpe")
	var second := FallingDebris.new()
	second.player = player
	second.position = Vector2(12.0, 5.0) * GameConfig.PX_PER_M
	world.add_child(second)
	var hurt := player.health.current
	second.drop()
	await frames(int(second.warn_time * 60.0) + 4)
	assert_almost(player.health.current, hurt, "longe da sombra, nada acontece", 0.01)


func test_the_parking_lot_guides_to_the_hole_in_the_fence() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	Story.state.set_flag(&"marco_chegou_ao_estacionamento")
	var level := _open(PARKING)
	await frames(2)
	var caio := level.party.member(&"caio")
	assert_true(caio != null and caio.is_guiding(), "o Caio vai na frente até a grade")
	assert_eq(Story.objective.id, &"sair_do_campus", "o objetivo é sair do campus")
	assert_true(level.enemies.alive_count() >= 8, "o portão virou um funil de infectados")
	(level.piece("PertoDaMoca") as TriggerZone).entered.emit(level.player)
	await frames(200)
	assert_true(Story.state.has_flag(&"cobriu_o_nariz"), "a Lia manda cobrir o nariz")
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	(level.piece("PassouPelaGrade") as TriggerZone).entered.emit(level.player)
	await frames(70)
	assert_true(Story.state.has_flag(&"marco_saiu_do_campus"), "passar pela grade é um marco")
	assert_eq(asked, [&"avenida", &"campus"] as Array[StringName], "e leva à avenida")


func test_leaving_alone_regroups_with_low_trust() -> void:
	Story.state.set_flag(&"saiu_sozinho")
	Story.state.set_flag(&"marco_chegou_ao_estacionamento")
	Story.state.add_trust(&"caio", -3)
	var level := _open(PARKING)
	await frames(2)
	assert_eq(level.party.members().size(), 0, "quem saiu sozinho chega sozinho")
	await frames(int((6.0 + 1.2) * 60.0) + 20)
	assert_true(level.dialogue_box.is_open(), "o Caio e a Lia chegam e cobram")
	await _finish_dialogue(level, 0)
	assert_eq(level.party.members().size(), 2, "o grupo segue junto")
	assert_true(Story.state.chose(&"caio_foi_embora", &"professor"), "perguntou do professor")
	assert_true(Story.state.trust_of(&"caio") < 0, "com a confiança lá embaixo")
	assert_true(level.party.member(&"caio").is_guiding(), "e o Caio guia até a grade")


func test_leaving_alone_from_the_collapse() -> void:
	var level := await _collapse()
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	(level.piece("EscadaPrincipal") as Interactable).interact(level.player)
	await frames(100)
	assert_true(Story.state.has_flag(&"saiu_sozinho"), "descer antes de ajudar é sair sozinho")
	assert_eq(level.party.members().size(), 0, "o Caio fica para trás")
	assert_eq(
		asked,
		[&"estacionamento", &"escada_principal"] as Array[StringName],
		"pela escada principal"
	)
	var pending := Session.peek_pending()
	assert_eq(pending.members.size(), 1, "só o protagonista vai")


# O instituto depois do clarão, sem a abertura (o marco dela já passou), com o Caio.
func _collapse() -> GameLevel:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"marco_clarao")
	var level := _open(COLLAPSE)
	await frames(2)
	return level


# Avança a conversa até ela fechar, escolhendo a opção `choice` quando houver (-1: só
# avançar).
func _finish_dialogue(level: GameLevel, choice: int) -> void:
	for _try: int in 30:
		if not level.dialogue_box.is_open():
			return
		if choice > 0 and not level.dialogue_box.choice_texts().is_empty():
			for _step: int in choice:
				await tap(InputScheme.MOVE_DOWN)
				await frames(1)
		await tap(InputScheme.INTERACT)
		await frames(2)


func _open(scene: PackedScene) -> GameLevel:
	var level := scene.instantiate() as GameLevel
	level.acts_on_travel = false
	world.add_child(level)
	return level
