extends FlowCase
## Fluxo da etapa 4, diálogos: falar com um companheiro abre a caixa e pausa o jogo; as
## escolhas ficam registradas e mudam a confiança; examinar um objeto abre uma conversa com
## o comentário dele (e o do companheiro por perto); as falas do roteiro esperam a vez numa
## fila e o roteiro só segue depois delas (RF14.1 a RF14.4, CP03 e CP05), com entrada
## simulada e física real.

const START := Vector2(10.0, 10.0)

var _player: Player
var _party: Party
var _caio: Companion
var _state: StoryState
var _box: DialogueBox
var _events: PackedStringArray


func before_each() -> void:
	_player = spawn_player(START)
	_party = spawn_party(_player)
	_caio = _party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.0, 0.0))
	_state = StoryState.new()
	_box = DialogueBox.new()
	world.add_child(_box)
	_events = PackedStringArray()
	_box.opened.connect(func(id: StringName) -> void: _events.append("abriu:%s" % id))
	_box.closed.connect(func(id: StringName) -> void: _events.append("fechou:%s" % id))
	var dialogue := DialogueLoader.load_named("sala_caio")
	_caio.talk_requested.connect(func(_by: Player) -> void: _box.open(dialogue, _state))


func test_talking_opens_the_box_and_pauses_the_game() -> void:
	await frames(8)
	assert_false(_box.is_open(), "antes de falar, a caixa está fechada")
	await tap(InputScheme.INTERACT)
	assert_true(_box.is_open(), "Interagir perto do companheiro abre o diálogo (RF14.3)")
	assert_true(tree.paused, "e o jogo pausa")
	assert_eq(_box.speaker_text(), "Caio", "a caixa mostra quem fala")
	assert_true(_box.line_text().begins_with("Essa sala"), "e a primeira fala")
	assert_eq(_events, PackedStringArray(["abriu:sala_caio"]), "a abertura é avisada")
	var before := position_m(_player)
	press(InputScheme.MOVE_RIGHT)
	await frames(30)
	release(InputScheme.MOVE_RIGHT)
	assert_vector_almost(position_m(_player), before, "com o jogo pausado, o protagonista não anda")


func test_the_press_that_opens_does_not_skip_the_first_line() -> void:
	await frames(8)
	press(InputScheme.INTERACT)
	await frames(20)
	assert_true(_box.is_open(), "o diálogo abriu")
	assert_true(
		_box.line_text().begins_with("Essa sala"), "segurar o botão não pula a primeira fala"
	)
	release(InputScheme.INTERACT)
	await frames(3)
	assert_true(_box.line_text().begins_with("Essa sala"), "nem soltar")


func test_a_whole_conversation_with_a_choice() -> void:
	await _open_talk()
	await _confirm(InputScheme.INTERACT)
	assert_true(
		_box.line_text().begins_with("Tem uma horda"), "Interagir passa para a fala seguinte"
	)
	assert_eq(_box.choice_texts().size(), 0, "ainda sem opções")
	await _confirm(InputScheme.ATTACK)
	assert_eq(_box.choice_texts().size(), 3, "no fim das falas, as opções aparecem (até 4)")
	assert_true(_box.line_text().begins_with("Tem uma horda"), "com a pergunta ainda na tela")
	assert_eq(_box.selected_choice(), 0, "a primeira começa marcada")
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(_box.selected_choice(), 1, "baixo marca a seguinte")
	await _tap_ui(&"ui_down")
	assert_eq(_box.selected_choice(), 2, "a seta para baixo também")
	await _tap_ui(InputScheme.MOVE_DOWN)
	assert_eq(_box.selected_choice(), 0, "da última, volta para a primeira")
	await _tap_ui(InputScheme.MOVE_UP)
	assert_eq(_box.selected_choice(), 2, "cima, da primeira, vai para a última")
	await _tap_ui(&"ui_up")
	await _tap_ui(InputScheme.MOVE_UP)
	assert_eq(_box.selected_choice(), 0, "e volta")
	assert_eq(_state.choice_count(), 0, "trocar de opção não escolhe nada")
	await _confirm(&"ui_accept")
	assert_true(_state.chose(&"sala_caio", &"alarme"), "a escolha fica registrada (RF14.4)")
	assert_eq(_state.trust_of(&"caio"), 1, "e muda a confiança do Caio (CP05)")
	assert_true(_state.has_flag(&"sala_caio_conversou"), "o marco da conversa foi ligado")
	assert_true(_box.line_text().begins_with("Boa."), "o Caio responde à escolha")
	assert_eq(_box.choice_texts().size(), 0, "as opções saem da tela")
	assert_true(tree.paused, "o jogo segue pausado até o fim da conversa")
	await _confirm(InputScheme.INTERACT)
	assert_false(_box.is_open(), "depois da última fala, a caixa fecha")
	assert_false(tree.paused, "e o jogo volta")
	assert_eq(
		_events,
		PackedStringArray(["abriu:sala_caio", "fechou:sala_caio"]),
		"o fechamento é avisado"
	)
	await frames(10)
	assert_false(_box.is_open(), "o aperto que fechou a conversa não abre outra")
	press(InputScheme.MOVE_LEFT)
	await frames(20)
	assert_true(position_m(_player).x < START.x - 0.5, "e o protagonista volta a andar")


func test_high_trust_offers_a_fourth_choice() -> void:
	_state.set_flag(&"sala_caio_conversou")
	_state.add_trust(&"caio", 2)
	await _open_talk()
	assert_true(_box.line_text().begins_with("Fala."), "com confiança alta, a recepção muda (CP05)")
	await _confirm(InputScheme.INTERACT)
	await _confirm(InputScheme.INTERACT)
	assert_eq(_box.choice_texts().size(), 4, "e a caixa mostra a quarta opção")
	assert_true(_box.choice_texts()[2].begins_with("Tu decide"), "a opção que depende da confiança")


func test_examining_opens_a_conversation_with_both_comments() -> void:
	var queue := _spawn_queue()
	var board := _spawn_board(START + Vector2(-0.6, 0.0))
	board.remarked.connect(func(lines: Array[DialogueLine]) -> void: _say(queue, lines))
	var examined: Array[int] = [0]
	board.examined.connect(func(_by: Player) -> void: examined[0] += 1)
	await frames(8)
	await tap(InputScheme.INTERACT)
	assert_eq(examined[0], 1, "Interagir examina o objeto mais próximo (RF14.2)")
	assert_true(_box.is_open(), "o comentário abre a caixa de diálogo")
	assert_true(tree.paused, "e o jogo para")
	assert_eq(_box.speaker_text(), Player.SURVIVOR_NAME, "quem fala é o protagonista")
	assert_eq(_box.line_text(), "Um quadro de avisos.", "com o comentário dele")
	await frames(10)
	assert_eq(_box.line_text(), "Um quadro de avisos.", "o aperto que abriu não pula a fala")
	await _confirm(InputScheme.INTERACT)
	assert_eq(_box.speaker_text(), "Caio", "o companheiro comenta em seguida (CP03)")
	assert_eq(_box.line_text(), "Ninguém vem buscar.", "na mesma conversa")
	await _confirm(InputScheme.INTERACT)
	await frames(2)
	assert_false(_box.is_open(), "e a conversa fecha")
	assert_false(tree.paused, "devolvendo o jogo")


func test_a_far_companion_does_not_comment() -> void:
	var board := _spawn_board(START + Vector2(-0.6, 0.0))
	_caio.global_position = (START + Vector2(20.0, 0.0)) * GameConfig.PX_PER_M
	var lines := board.remark_lines()
	assert_eq(lines.size(), 1, "de longe, o companheiro não viu: só o protagonista comenta")
	_caio.global_position = (START + Vector2(1.0, 0.0)) * GameConfig.PX_PER_M
	_caio.take_hit(enemy_hit(999.0))
	assert_eq(board.remark_lines().size(), 1, "caído, ele também não comenta")


func test_the_script_waits_for_the_conversation() -> void:
	var queue := _spawn_queue()
	var steps := PackedStringArray()
	var scene := func() -> void:
		steps.append("antes")
		await _say(queue, [DialogueLine.of("Caio", "Primeira."), DialogueLine.of("", "(Fim.)")])
		steps.append("depois")
	scene.call()
	assert_true(_box.is_open(), "a fala do roteiro abre a caixa na hora")
	assert_true(tree.paused, "e o jogo para")
	assert_eq(steps, PackedStringArray(["antes"]), "o roteiro espera a conversa")
	await frames(60)
	assert_eq(steps, PackedStringArray(["antes"]), "mesmo depois de um segundo, parado")
	assert_eq(_box.line_text(), "Primeira.", "a primeira fala não é pulada sem aperto")
	await _confirm(InputScheme.INTERACT)
	assert_eq(_box.speaker_text(), "", "a narração não tem nome em cima")
	await _confirm(InputScheme.INTERACT)
	await frames(2)
	assert_false(_box.is_open(), "a conversa termina")
	assert_eq(steps, PackedStringArray(["antes", "depois"]), "e só então o roteiro segue")
	assert_false(tree.paused, "com o jogo de volta")


func test_a_second_conversation_waits_its_turn() -> void:
	var queue := _spawn_queue()
	var ended := PackedStringArray()
	queue.finished.connect(func(id: StringName) -> void: ended.append(String(id)))
	_say(queue, [DialogueLine.of("Caio", "Primeira.")], &"um")
	_say(queue, [DialogueLine.of("Lia", "Segunda.")], &"dois")
	assert_eq(queue.pending_count(), 1, "com a caixa ocupada, a segunda espera na fila")
	assert_eq(_box.line_text(), "Primeira.", "a primeira continua na tela")
	await frames(2)
	await _confirm(InputScheme.INTERACT)
	assert_true(_box.is_open(), "quando a primeira fecha, a segunda abre")
	assert_eq(_box.line_text(), "Segunda.", "sem se perder")
	assert_eq(ended, PackedStringArray(["um"]), "a primeira terminou")
	await frames(5)
	assert_eq(_box.line_text(), "Segunda.", "o aperto que fechou a primeira não pula a segunda")
	await _confirm(InputScheme.INTERACT)
	await frames(2)
	assert_false(_box.is_open(), "a fila esvazia")
	assert_eq(ended, PackedStringArray(["um", "dois"]), "na ordem")
	assert_false(queue.is_busy(), "e fica livre")


func test_an_empty_conversation_never_holds_the_script() -> void:
	var queue := _spawn_queue()
	var empty: Array[DialogueLine] = [null]
	var ended: Array[int] = [0]
	_say(queue, empty).connect(func(_id: StringName) -> void: ended[0] += 1)
	assert_false(_box.is_open(), "sem falas, a caixa não abre")
	assert_false(tree.paused, "nem o jogo para")
	await frames(1)
	assert_eq(ended[0], 1, "e o roteiro que esperava segue no quadro seguinte")
	var broken: Signal = queue.enqueue(null, &"quebrado")
	broken.connect(func(_id: StringName) -> void: ended[0] += 1)
	await frames(1)
	assert_eq(ended[0], 2, "um diálogo que não abre também termina")


func test_a_conversation_waits_for_an_open_menu() -> void:
	var queue := _spawn_queue()
	var menu := Node.new()
	world.add_child(menu)
	GamePause.hold(menu)
	_say(queue, [DialogueLine.of("Lia", "Depois do menu.")])
	await frames(5)
	assert_false(_box.is_open(), "com um menu segurando a pausa, a caixa não abre por cima")
	GamePause.release(menu)
	await frames(2)
	assert_true(_box.is_open(), "o menu fechou: a conversa abre")
	assert_eq(_box.line_text(), "Depois do menu.", "a que esperava")


func test_objects_come_before_small_talk() -> void:
	# O quadro fica ao alcance, mas mais longe que o Caio.
	var board := _spawn_board(START + Vector2(0.0, -1.3))
	var examined: Array[int] = [0]
	board.examined.connect(func(_by: Player) -> void: examined[0] += 1)
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	world.add_child(prompt)
	await frames(8)
	assert_eq(prompt.text(), "[E] Examinar", "com um objeto ao alcance, o aviso é o dele")
	await tap(InputScheme.INTERACT)
	assert_eq(examined[0], 1, "Interagir examina o objeto, mesmo com um companheiro mais perto")
	assert_false(_box.is_open(), "e não abre conversa")
	_caio.take_hit(enemy_hit(999.0))
	await frames(8)
	assert_eq(prompt.text(), "[E] segure: Levantar", "levantar quem caiu vem antes de tudo (CB08)")


func test_the_prompt_does_not_cover_a_player_above_the_target() -> void:
	# Quem sobe uma escada fica acima do ponto dela: o aviso sobe junto, sem cobri-lo.
	_spawn_board(START + Vector2(0.0, 1.0))
	_caio.global_position = (START + Vector2(4.0, 0.0)) * GameConfig.PX_PER_M
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	world.add_child(prompt)
	await frames(8)
	assert_eq(prompt.text(), "[E] Examinar", "o quadro abaixo está ao alcance")
	var label := prompt.get_child(0) as Label
	var player_top := _player.global_position.y - GameConfig.to_px(_player.body_radius_m())
	assert_true(
		label.global_position.y + label.size.y <= player_top,
		"o aviso fica acima do protagonista, e não em cima dele"
	)


func test_the_prompt_hides_while_a_cutscene_holds_the_controls() -> void:
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	world.add_child(prompt)
	await frames(8)
	assert_eq(prompt.text(), "[E] Falar", "no controle, o aviso aparece")
	_player.controls_enabled = false
	await frames(2)
	assert_eq(prompt.text(), "", "numa cena sem controle, o aviso some")
	assert_false((prompt.get_child(0) as Label).visible, "nem o texto fica na tela")
	_player.controls_enabled = true
	await frames(2)
	assert_eq(prompt.text(), "[E] Falar", "e volta com o controle")


func test_no_talk_prompt_when_the_place_has_nothing_to_say() -> void:
	# Um "Falar" que não abre nada promete o que não há: sem conversa, nada de aviso.
	var has_talk: Array[bool] = [false]
	_caio.talk_available = func() -> bool: return has_talk[0]
	_caio.refresh_talk()
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	world.add_child(prompt)
	await frames(8)
	assert_eq(prompt.text(), "", "sem conversa no lugar, o Caio não mostra 'Falar'")
	has_talk[0] = true
	await frames(Companion.PERCEPTION_INTERVAL + 2)
	assert_eq(prompt.text(), "[E] Falar", "com conversa, o aviso volta")
	has_talk[0] = false
	_caio.take_hit(enemy_hit(999.0))
	await frames(8)
	assert_eq(prompt.text(), "[E] segure: Levantar", "caído, ele sempre pode ser levantado")


func test_the_prompt_hides_while_the_dialogue_is_open() -> void:
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	world.add_child(prompt)
	await frames(8)
	assert_eq(prompt.text(), "[E] Falar", "antes da conversa, o aviso aparece")
	await tap(InputScheme.INTERACT)
	assert_true(_box.is_open(), "a conversa abre")
	assert_eq(prompt.text(), "", "com a caixa aberta, o aviso some")
	assert_false((prompt.get_child(0) as Label).visible, "nem o texto fica na tela")
	for _try: int in 30:
		if not _box.is_open():
			break
		await _confirm(InputScheme.INTERACT)
	assert_false(_box.is_open(), "a conversa termina")
	await frames(2)
	assert_eq(prompt.text(), "[E] Falar", "e o aviso volta")


func test_a_fallen_companion_does_not_talk() -> void:
	_caio.take_hit(enemy_hit(999.0))
	await frames(8)
	await tap(InputScheme.INTERACT)
	await frames(3)
	assert_false(_box.is_open(), "um toque em quem está caído não abre conversa")
	assert_true(_caio.is_downed(), "nem o levanta: é preciso segurar")


func test_box_refuses_what_it_cannot_show() -> void:
	assert_false(_box.open(null, _state), "sem diálogo, a caixa não abre")
	var broken := DialogueScript.new()
	broken.start = "nao_existe"
	assert_false(_box.open(broken, _state), "nem com um diálogo sem começo")
	assert_false(tree.paused, "e o jogo não pausa")
	assert_eq(_events.size(), 0, "nada é avisado")
	var dialogue := DialogueLoader.load_named("sala_lia")
	assert_true(_box.open(dialogue, _state), "um diálogo válido abre")
	assert_false(_box.open(dialogue, _state), "mas não por cima de outro")
	await frames(2)
	await _confirm(InputScheme.INTERACT)
	assert_false(_box.is_open(), "a conversa de uma fala só fecha no primeiro avanço")
	assert_true(_state.has_flag(&"sala_lia_conversou"), "e o marco dela fica ligado")
	assert_eq(
		_events, PackedStringArray(["abriu:sala_lia", "fechou:sala_lia"]), "com os dois avisos"
	)


func test_camera_zooms_in_while_the_game_is_paused() -> void:
	var camera := FollowCamera.new()
	camera.target = _player
	world.add_child(camera)
	await frames(2)
	camera.set_dialogue_focus(true)
	tree.paused = true
	await frames(30)
	assert_almost(
		camera.zoom.x, 1.5 * 1.12, "nos diálogos a câmera se aproxima, mesmo pausado", 0.01
	)
	tree.paused = false
	camera.set_dialogue_focus(false)
	await frames(30)
	assert_almost(camera.zoom.x, 1.5, "e volta ao zoom fixo depois (MV11)", 0.01)


# Chega perto o bastante para o aviso aparecer, fala com o Caio e solta o botão.
func _open_talk() -> void:
	await frames(8)
	await tap(InputScheme.INTERACT)
	await frames(2)


# Um toque num botão de avançar, com um quadro de folga depois.
func _confirm(action: StringName) -> void:
	await tap(action)
	await frames(1)


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)


func _spawn_board(position: Vector2) -> PointOfInterest:
	var board := PointOfInterest.new()
	board.party = _party
	board.comment = "Um quadro de avisos."
	board.companion_id = &"caio"
	board.companion_comment = "Ninguém vem buscar."
	board.position = position * GameConfig.PX_PER_M
	world.add_child(board)
	return board


func _spawn_queue() -> ConversationQueue:
	var queue := ConversationQueue.new()
	queue.box = _box
	world.add_child(queue)
	return queue


func _say(queue: ConversationQueue, lines: Array[DialogueLine], id: StringName = &"fala") -> Signal:
	return queue.enqueue(DialogueScript.from_lines(id, lines), id)
