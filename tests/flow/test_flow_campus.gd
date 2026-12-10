extends StoryCase
## As cenas 3 a 5 do prólogo, montadas como no jogo: o Caio que entra no grupo e guia, a
## prova com a Lia, o professor e os sinais antes do clarão, a escolha explícita de quem
## ajudar e o ferimento que ela deixa, o primeiro infectado, a esquiva com a dica, a
## decisão do professor, e o estacionamento: a regra da Lia, o pé de cabra que liga o
## ataque, a moça da cantina e os dois que vêm por trás.

const INSTITUTE: PackedScene = preload("res://src/places/instituto.tscn")
const EXAM_ROOM: PackedScene = preload("res://src/places/sala_de_prova.tscn")
const COLLAPSE: PackedScene = preload("res://src/places/instituto_queda.tscn")
const PARKING: PackedScene = preload("res://src/places/estacionamento.tscn")
const COLLAPSE_SCRIPT: GDScript = preload("res://src/places/instituto_queda.gd")
const EXAM_SCRIPT: GDScript = preload("res://src/places/sala_de_prova.gd")
## O limite do resgate inteiro (escurecer, o resultado, o primeiro infectado), em passos.
const RESCUE_FRAMES: int = 720
## Sentar (o Caio diz quem é a Lia, o professor manda virar) e os sinais antes do clarão.
const SIT_FRAMES: int = 960
const OMENS_FRAMES: int = 900
## A Lia manda cobrir o nariz, diz a regra, e a moça vira.
const GIRL_TURN_FRAMES: int = 480
const CHOICES: PackedStringArray = ["Ajudar o professor Abel", "Ajudar a Lia"]
const ABEL_CHOICE: int = 0
const LIA_CHOICE: int = 1

var _notices: PackedStringArray = PackedStringArray()


func test_caio_joins_after_the_coffee_and_guides_to_the_stairs() -> void:
	# Sem a abertura (o marco dela já passou), para o controle estar com o jogador.
	Story.state.set_flag(&"marco_chegou_ao_instituto")
	var level := open_level(INSTITUTE)
	await frames(1)
	assert_eq(level.party.members().size(), 0, "o Caio ainda é uma pessoa na porta")
	var stairs := level.piece("SubirEscada") as Exit
	assert_false(stairs.is_open(), "a escada espera a conversa")
	(level.get_node("Pontos/Caio") as Npc).talked.emit(level.player)
	assert_true(level.dialogue_box.is_open(), "falar com ele abre a conversa dos cafés")
	await finish_dialogue(level, 0)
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
	assert_false(level.dialogue_box.is_open(), "longe do caminho, ninguém chama: a seta guia")
	assert_true(Story.objective.has_target, "com o objetivo apontando a escada")


func test_the_exam_is_one_step_at_a_time() -> void:
	Story.state.set_flag(&"grupo_caio")
	var level := open_level(EXAM_ROOM)
	await frames(1)
	var caio := level.party.member(&"caio")
	assert_true(caio != null and caio.is_guiding(), "o Caio vai para a carteira dele")
	var desk := level.piece("MinhaCarteira") as Interactable
	var abel := level.piece("Abel") as Npc
	var lia := level.piece("Lia") as Npc
	assert_eq(level.step(), EXAM_SCRIPT.Step.GREET, "primeiro, pegar a prova")
	assert_false(desk.enabled, "a carteira ainda não chama")
	assert_eq(abel.prompt, "Pegar a prova", "o professor diz o que se faz com ele")
	abel.talked.emit(level.player)
	assert_true(level.dialogue_box.is_open(), "o professor fala na caixa, uma fala por vez")
	await finish_dialogue(level, -1)
	await frames(2)
	assert_true(Story.state.has_met(&"abel"), "o professor fica conhecido")
	assert_true(Story.state.has_met(&"lia"), "e a Lia também")
	assert_true(level.cutscene.has_control(), "o controle volta enquanto a Lia sai")
	assert_eq(level.step(), EXAM_SCRIPT.Step.SIT, "agora, sentar")
	assert_true((level.piece("Porta") as Exit).locked, "a porta da sala fecha")
	await frames(240)
	assert_false(lia.visible, "a Lia vai para o laboratório")
	desk.interact(level.player)
	assert_false(level.cutscene.has_control(), "sentar tira o controle por um instante")
	assert_true(level.dialogue_box.is_open(), "o Caio fala na caixa, que para o jogo")
	var lines := await _read_until(level, EXAM_SCRIPT.Step.TURN, SIT_FRAMES)
	assert_true(lines[0].begins_with("Caio: A que saiu é a Lia"), "o Caio diz quem é a Lia")
	assert_eq(lines[1], "Abel: Podem virar.", "e o professor manda virar")
	assert_true(level.cutscene.has_control(), "o controle volta")
	desk.interact(level.player)
	assert_false(level.cutscene.has_control(), "virar começa os sinais, sem controle")
	assert_true(desk.prompt != "Responder", "ainda não dá para responder")
	lines = await _read_until(level, EXAM_SCRIPT.Step.ANSWER, OMENS_FRAMES)
	assert_true(lines[0].begins_with("Você: (Questão 1."), "a questão")
	assert_true(lines[1].begins_with("Estudante: Alerta da Defesa Civil"), "o alerta no celular")
	assert_eq(lines[lines.size() - 1], "Caio: Que isso?", "e o tremor, por último")
	assert_true(Story.state.has_flag(&"viu_os_sinais"), "o alerta, a luz e o tremor")
	var light := level.piece("Luz") as CanvasModulate
	assert_true(light.color.b < 0.8, "a luz da sala muda de cor")
	assert_true(level.cutscene.has_control(), "depois dos sinais, o controle volta")
	assert_eq(desk.prompt, "Responder", "com o aviso certo")
	assert_eq(Story.objective.text, "Responda a questão 1.", "e o objetivo diz isso")


func test_a_saved_exam_resumes_at_the_same_step() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"pegou_a_prova")
	var level := open_level(EXAM_ROOM)
	await frames(1)
	assert_eq(level.step(), EXAM_SCRIPT.Step.SIT, "quem já pegou a prova senta")
	assert_false((level.piece("Lia") as Npc).visible, "e a Lia já saiu")
	level.queue_free()
	await frames(2)
	Story.state.set_flag(&"sentou_na_prova")
	level = open_level(EXAM_ROOM)
	await frames(1)
	assert_eq(level.step(), EXAM_SCRIPT.Step.TURN, "quem já sentou vira a prova")


func test_the_fall_asks_who_to_help_with_an_explicit_choice() -> void:
	var level := await _collapse()
	assert_true(level.dialogue_box.is_open(), "o Caio pergunta quem cada um tira")
	await _reach_choices(level)
	assert_eq(level.dialogue_box.choice_texts(), CHOICES, "com os dois nomes, explícitos")
	assert_eq(level.rescue(), COLLAPSE_SCRIPT.Rescue.NONE, "sem escolha, ninguém foi tirado")
	assert_false(level.player.armed, "o protagonista está de mão vazia")
	assert_false(level.player.combat_enabled, "e não ataca")
	assert_true(level.piece("PeDeCabra") == null, "o pé de cabra saiu desta cena")


func test_helping_the_professor_strains_the_back() -> void:
	var level := await _collapse()
	await _choose(level, ABEL_CHOICE)
	assert_eq(level.rescue(), COLLAPSE_SCRIPT.Rescue.ABEL, "ele tirou o professor")
	assert_true(Story.state.has_flag(&"resgatou_abel"), "a história marca isso")
	assert_true(
		level.player.survivor.injuries.has(Injury.Kind.STRAINED_BACK),
		"erguer a viga na força distende as costas"
	)
	assert_false(level.player.survivor.injuries.has(Injury.Kind.CUT), "só o ferimento dele")
	var caio := level.party.member(&"caio")
	assert_eq(caio.survivor.injuries.count(), 0, "o Caio faz o outro resgate e sai ileso")
	assert_true(level.party.member(&"lia") != null, "a Lia entra no grupo")
	assert_true((level.piece("Abel") as Npc).is_following(), "o professor vai apoiado")
	assert_true(Story.state.has_flag(&"marco_resgate"), "o resgate é um marco")
	assert_true(level.piece("Renan") == null, "o Renan virou o primeiro infectado")
	assert_true(level.enemies.alive_count() >= 4, "e a escada principal está tomada")
	assert_eq(Story.objective.id, &"fugir_pela_escada_de_incendio", "o objetivo é fugir")
	assert_true(level.cutscene.has_control(), "o controle volta para correr")
	assert_false(level.player.combat_enabled, "sem arma, ele não ataca")


func test_helping_lia_cuts_the_hand_and_wins_her_trust() -> void:
	var level := await _collapse()
	var before := Story.state.trust_of(&"lia")
	await _choose(level, LIA_CHOICE)
	assert_eq(level.rescue(), COLLAPSE_SCRIPT.Rescue.LIA, "ele abriu a porta do laboratório")
	assert_true(Story.state.has_flag(&"resgatou_lia"), "a história marca isso")
	assert_true(level.player.survivor.injuries.has(Injury.Kind.CUT), "o vidro corta a mão")
	assert_false(
		level.player.survivor.injuries.has(Injury.Kind.STRAINED_BACK), "só o ferimento dele"
	)
	assert_true(Story.state.trust_of(&"lia") > before, "a Lia confia em quem abriu a porta dela")
	var abel := level.piece("Abel") as Npc
	assert_true(abel.is_following(), "o Caio tirou o professor, que vai apoiado nele")


func test_the_dodge_hint_comes_right_before_the_first_shadow() -> void:
	var level := await _collapse()
	await _choose(level, ABEL_CHOICE)
	_listen_to_notices()
	var first := level.piece("Teto1") as FallingDebris
	(level.piece("Desabamento1") as TriggerZone).entered.emit(level.player)
	var hint := InputPrompts.hint(InputScheme.DODGE, "esquivar", false)
	assert_true(_notices.has(hint), "a dica mostra o botão de esquivar")
	assert_false(first.is_falling(), "antes da primeira sombra")
	await frames(40)
	assert_true(first.is_falling(), "depois, a sombra aparece")
	assert_true(first.warn_time >= 1.5, "e a primeira cai devagar")
	(level.piece("Desabamento2") as TriggerZone).entered.emit(level.player)
	await frames(2)
	assert_true((level.piece("Teto2") as FallingDebris).is_falling(), "depois, em sequência")
	await frames(90)
	assert_true((level.piece("Teto4") as FallingDebris).is_falling(), "até a última")
	_stop_listening()


func test_the_main_stairs_no_longer_leave_alone() -> void:
	var level := await _collapse()
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, _entry: StringName) -> void: asked.append(place)
	)
	(level.piece("EscadaPrincipal") as Interactable).interact(level.player)
	await frames(10)
	assert_false(Story.state.has_flag(&"saiu_sozinho"), "não há mais sair sozinho")
	assert_eq(asked.size(), 0, "a escada principal não leva a lugar nenhum")
	assert_true(level.party.member(&"caio") != null, "o Caio continua junto")


func test_the_professor_stays_at_the_fire_door() -> void:
	var level := await _collapse()
	await _choose(level, ABEL_CHOICE)
	var exit := level.piece("EscadaDeIncendio") as Exit
	assert_false(exit.is_open(), "antes da decisão, a escada de incêndio espera")
	level.player.global_position = Vector2(27.4, 12.2) * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	await frames(240)
	assert_true(level.dialogue_box.is_open(), "na porta, o professor fala")
	await finish_dialogue(level, -1)
	await frames(2)
	assert_true(exit.is_open(), "a escada de incêndio libera")
	var abel := level.piece("Abel") as Npc
	assert_false(abel.is_following(), "o professor fica")
	assert_eq(abel.comment, "Faz a conta.", "e repete isso se o puxarem")
	assert_true((level.piece("OlharParaTras") as Interactable).enabled, "dá para olhar para trás")
	assert_true(Story.state.has_flag(&"marco_professor_ficou"), "a decisão é um marco")


# Andando de verdade até a porta: o professor senta ao lado da escada, mas o botão vai
# para a saída, nas duas escolhas (antes, ele tomava o botão e ninguém saía).
func test_walking_to_the_fire_escape_leaves_with_either_rescue() -> void:
	for choice: int in [ABEL_CHOICE, LIA_CHOICE]:
		Story.reset()
		var level := await _collapse()
		await _choose(level, choice)
		var asked: Array[StringName] = []
		level.place_change_requested.connect(
			func(place: StringName, _entry: StringName) -> void: asked.append(place)
		)
		await _walk_right_through_the_door(level)
		var exit := level.piece("EscadaDeIncendio") as Exit
		assert_true(exit.is_open(), "a escada de incêndio libera (%d)" % choice)
		assert_eq(level.player.focus, exit, "encostado na porta, o botão é da saída (%d)" % choice)
		assert_eq((level.piece("Abel") as Npc).prompt, "Falar", "o professor não tem mais viga")
		await tap(InputScheme.INTERACT)
		await frames(5)
		assert_eq(asked, [&"estacionamento"] as Array[StringName], "e o grupo desce (%d)" % choice)
		level.queue_free()
		await frames(2)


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


func test_the_parking_lot_teaches_the_attack_with_the_crowbar() -> void:
	_listen_to_notices()
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"grupo_lia")
	Story.state.set_flag(&"marco_chegou_ao_estacionamento")
	var level := open_level(PARKING)
	await frames(2)
	var caio := level.party.member(&"caio")
	assert_true(caio != null and caio.is_guiding(), "o Caio vai na frente até a grade")
	assert_eq(Story.objective.id, &"sair_do_campus", "o objetivo é sair do campus")
	assert_true(level.enemies.alive_count() >= 8, "o portão virou um funil de infectados")
	assert_false(level.player.armed, "ele chega de mão vazia")
	assert_false(level.player.combat_enabled, "e não ataca")
	var before := level.enemies.alive_count()
	(level.piece("PertoDaMoca") as TriggerZone).entered.emit(level.player)
	assert_false(level.cutscene.has_control(), "a Lia fala sem pressa")
	var talk := await play(level, GIRL_TURN_FRAMES)
	assert_true(talk.size() >= 4, "a moça, a Lia e o protagonista numa conversa só")
	assert_true(Story.state.has_flag(&"cobriu_o_nariz"), "a Lia manda cobrir o nariz")
	assert_true(level.girl() != null, "a moça da cantina vira")
	assert_true(level.piece("Moca") == null, "a moça de antes sai de cena")
	assert_eq(level.enemies.alive_count(), before + 1, "um infectado a mais, devagar")
	assert_true(level.girl().data.chase_speed < 2.0, "ela anda devagar")
	assert_eq(Story.objective.id, &"pegar_o_pe_de_cabra", "o objetivo é pegar o pé de cabra")
	assert_true(level.cutscene.has_control(), "o controle volta")
	assert_false(level.player.combat_enabled, "antes do pé de cabra, nada de ataque")
	(level.piece("PeDeCabra") as Interactable).interact(level.player)
	assert_true(level.dialogue_box.is_open(), "pegar o pé de cabra para a cena")
	await finish_dialogue(level)
	assert_true(level.player.armed, "o pé de cabra está na mão")
	assert_true(level.player.combat_enabled, "e o ataque liga")
	assert_true(Story.state.has_flag(Crowbar.FLAG), "a história marca isso")
	assert_true(level.piece("PeDeCabra") == null, "ele sai do chão")
	var hint := InputPrompts.hint(InputScheme.ATTACK, "atacar", false)
	assert_true(_notices.has(hint), "a dica mostra o botão de atacar")
	assert_eq(Story.objective.id, &"derrubar_a_moca", "o objetivo é derrubar a moça")
	level.girl().take_damage(1000.0)
	await frames(2)
	var pair := await read_dialogue(level)
	assert_eq(pair, PackedStringArray(["Caio: " + level.PAIR_LINE]), "o Caio avisa dos dois")
	assert_true(Story.state.has_flag(&"marco_moca_derrubada"), "derrubar a moça é um marco")
	assert_eq(level.enemies.alive_count(), before + 2, "e dois vêm por trás")
	assert_eq(Story.objective.id, &"sair_do_campus", "o buraco na grade está livre")
	var asked: Array[StringName] = []
	level.place_change_requested.connect(
		func(place: StringName, entry: StringName) -> void: asked.append_array([place, entry])
	)
	(level.piece("PassouPelaGrade") as TriggerZone).entered.emit(level.player)
	await frames(70)
	assert_true(Story.state.has_flag(&"marco_saiu_do_campus"), "passar pela grade é um marco")
	assert_eq(asked, [&"avenida", &"campus"] as Array[StringName], "e leva à avenida")
	_stop_listening()


func test_the_girl_falls_in_two_or_three_hits() -> void:
	var girl := load("res://data/enemies/moca_da_cantina.tres") as InfectedData
	var crowbar := load("res://data/weapons/pe_de_cabra.tres") as WeaponData
	assert_true(girl.validate().is_empty(), "os dados da moça são válidos")
	var combo := crowbar.combo_damage
	assert_true(combo.size() >= 3, "o combo tem três golpes")
	assert_true(combo[0] < girl.max_health, "um golpe não basta")
	assert_true(combo[0] + combo[1] >= girl.max_health, "dois golpes derrubam")
	var cut := Injury.ATTACK_DAMAGE_SCALE
	assert_true((combo[0] + combo[1] + combo[2]) * cut >= girl.max_health, "com corte, três")
	assert_eq(girl.experience, 0, "ela não conta como luta")


func test_reaching_the_fence_unarmed_gets_the_crowbar_from_caio() -> void:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"marco_chegou_ao_estacionamento")
	var level := open_level(PARKING)
	await frames(2)
	assert_false(level.player.armed, "de mão vazia")
	(level.piece("PassouPelaGrade") as TriggerZone).entered.emit(level.player)
	assert_true(level.player.armed, "o Caio passa o pé de cabra")
	assert_true(Story.state.has_flag(Crowbar.FLAG), "e a avenida já o encontra na mão")


func test_an_old_save_of_leaving_alone_still_loads() -> void:
	Story.state.set_flag(&"saiu_sozinho")
	Story.state.set_flag(&"marco_chegou_ao_estacionamento")
	var level := open_level(PARKING)
	await frames(2)
	assert_eq(level.party.members().size(), 2, "o Caio e a Lia já estão no grupo")
	assert_true(Story.state.has_flag(&"grupo_refeito"), "a história marca o grupo refeito")
	assert_true(level.party.member(&"caio").is_guiding(), "e o Caio guia até a grade")


# O instituto depois do clarão, sem a abertura (o marco dela já passou), com o Caio: a
# pergunta de quem ajudar já está aberta.
func _collapse() -> GameLevel:
	Story.state.set_flag(&"grupo_caio")
	Story.state.set_flag(&"marco_clarao")
	var level := open_level(COLLAPSE)
	await frames(2)
	return level


# Avança a conversa até as escolhas aparecerem.
func _reach_choices(level: GameLevel) -> void:
	for _try: int in 20:
		if not level.dialogue_box.is_open() or not level.dialogue_box.choice_texts().is_empty():
			return
		await tap(InputScheme.INTERACT)
		await frames(2)


# Responde à pergunta do Caio e joga o resgate inteiro, lendo as conversas, até o marco.
func _choose(level: GameLevel, choice: int) -> void:
	await _reach_choices(level)
	await finish_dialogue(level, choice)
	for _step: int in RESCUE_FRAMES:
		if Story.state.has_flag(&"marco_resgate"):
			break
		await play(level, 1)
	await frames(2)


# Segura "direita" pelo corredor até a parede da porta, passando pela conversa do
# professor no caminho.
func _walk_right_through_the_door(level: GameLevel) -> void:
	press(InputScheme.MOVE_RIGHT)
	for _step: int in 50:
		await frames(15)
		if level.dialogue_box.is_open():
			release_all()
			await finish_dialogue(level, -1)
			await frames(30)
			press(InputScheme.MOVE_RIGHT)
	release_all()
	await frames(5)


# Joga até a cena chegar ao passo `target`, lendo as conversas no caminho, e devolve as
# falas lidas.
func _read_until(level: GameLevel, target: int, limit: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for _frame: int in limit:
		if level.step() == target:
			break
		lines.append_array(await play(level, 1))
	return lines


func _listen_to_notices() -> void:
	_notices.clear()
	if not Notices.posted.is_connected(_on_notice):
		Notices.posted.connect(_on_notice)


func _stop_listening() -> void:
	if Notices.posted.is_connected(_on_notice):
		Notices.posted.disconnect(_on_notice)


func _on_notice(text: String) -> void:
	_notices.append(text)
