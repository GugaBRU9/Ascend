extends FlowCase
## Fluxo da etapa 4, diálogos: falar com um companheiro abre a caixa e pausa o jogo; as
## escolhas ficam registradas e mudam a confiança; examinar um objeto mostra balões sem
## pausar (RF14.1 a RF14.4, CP03 e CP05), com entrada simulada e física real.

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


func test_examining_shows_comments_without_pausing() -> void:
	var board := _spawn_board(START + Vector2(-0.6, 0.0))
	var examined: Array[int] = [0]
	board.examined.connect(func(_by: Player) -> void: examined[0] += 1)
	await frames(8)
	await tap(InputScheme.INTERACT)
	assert_eq(examined[0], 1, "Interagir examina o objeto mais próximo (RF14.2)")
	assert_false(tree.paused, "sem pausar o jogo")
	assert_false(_box.is_open(), "e sem abrir a caixa de diálogo")
	assert_eq(_bubble_text(_player), "Um quadro de avisos.", "o protagonista comenta num balão")
	assert_eq(_bubble_text(_caio), "", "o companheiro espera a vez")
	await frames(100)
	assert_eq(_bubble_text(_caio), "Ninguém vem buscar.", "e comenta em seguida (CP03)")
	await frames(100)
	assert_eq(_bubble_text(_player), "", "o balão some sozinho")
	assert_eq(
		_bubble_text(_caio), "Ninguém vem buscar.", "o do companheiro, que veio depois, ainda não"
	)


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


func _bubble_text(speaker: Node2D) -> String:
	for child: Node in speaker.get_children():
		if child is SpeechBubble:
			return (child as SpeechBubble).text()
	return ""
