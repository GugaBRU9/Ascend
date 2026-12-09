extends GameLevel
## Cena 3, parte 2: a sala de prova. Existe para a escolha da cena 4: quando o prédio cai,
## o jogador escolhe entre tirar o professor Abel da viga ou a Lia do laboratório. Aqui ele
## conhece os dois e vê por que a Lia está no laboratório. A sala também mostra os sinais
## antes do clarão.
##
## Tudo é linear: um objetivo por vez, cada um com um motivo, e uma fala por vez na tela.
## 1. Pegar a prova com o professor: a conversa apresenta o Abel e manda a Lia ao
##    laboratório ao lado.
## 2. Sentar ao lado do Caio: ele diz quem é a Lia, e o professor manda virar.
## 3. Virar a prova: os sinais, um de cada vez (o alerta no celular, o professor, a luz e o
##    tremor).
## 4. Responder: a sala fica branca. É o clarão, o fim da cena.

enum Step { GREET, SIT, TURN, ANSWER, BUSY }

const TAKE_THE_EXAM: StringName = &"fazer_a_prova"
## O marco de quem já pegou a prova (a Lia já saiu para o laboratório).
const GOT_EXAM_FLAG: StringName = &"pegou_a_prova"
const SAT_FLAG: StringName = &"sentou_na_prova"
## O marco de quem já viu os sinais (o alerta, a luz, o tremor).
const OMENS_FLAG: StringName = &"viu_os_sinais"
const NEXT_PLACE: StringName = &"instituto_queda"
const CAIO: StringName = &"caio"
const ABEL_DIALOGUE: String = "abel_prova"
## A carteira do protagonista e a do Caio, ao lado, em metros.
const SEAT := Vector2(8.5, 6.6)
const CAIO_SEAT := Vector2(11.0, 6.6)
const DOOR := Vector2(1.5, 9.0)
## As falas da cena, cada uma sozinha na tela.
const CAIO_POINTS: String = "A que saiu é a Lia. Caloura. Gabaritou a primeira prova."
const ABEL_GO: String = "Podem virar."
const QUESTION: String = "(Questão 1. Uma esfera condutora de raio R...)"
const ALERT_READER: String = "Estudante1"
const ALERT_TEXT: String = 'Alerta da Defesa Civil? "Evento astronômico, fiquem em local fechado."'
const ABEL_PHONES: String = "Celular desligado, gente."
const CAIO_TREMOR: String = "Que isso?"
## Quanto tempo cada fala fica na tela, por caractere, e o mínimo; e a pausa entre duas.
const SECONDS_PER_CHAR: float = 0.045
const MIN_LINE_SECONDS: float = 1.6
const LINE_GAP: float = 0.3
const STRANGE_LIGHT := Color(1.0, 0.9, 0.7)
const LIGHT_TIME: float = 1.6
## Tremor da câmera nos sinais, em metros: leve, bem menor que o da queda.
const TREMOR_SHAKE: float = 0.14
const FLASH_TIME: float = 1.4
const FLASH_HOLD: float = 0.8

var _step: Step = Step.GREET
var _desk: Interactable


func _setup() -> void:
	_desk = piece("MinhaCarteira") as Interactable
	_desk.interacted.connect(_on_desk)


func _start() -> void:
	var caio := party.member(CAIO)
	if caio != null:
		caio.guide_to(CAIO_SEAT)
	if Story.state.has_flag(SAT_FLAG):
		_lia_left(false)
		_ready_to_turn()
	elif Story.state.has_flag(GOT_EXAM_FLAG):
		_lia_left(false)
		_ready_to_sit()
	else:
		_ready_to_greet()


## O passo da prova em que a cena está.
func step() -> Step:
	return _step


## Quanto tempo uma fala fica na tela: o bastante para ler, e nunca junto de outra.
static func line_seconds(text: String) -> float:
	return maxf(MIN_LINE_SECONDS, text.length() * SECONDS_PER_CHAR)


func _companion_dialogue(companion_id: StringName) -> String:
	return "caio_sala" if companion_id == CAIO else ""


func _on_npc_talked(npc: Npc) -> void:
	if npc.npc_id == &"abel" and _step == Step.GREET:
		_greet()
	else:
		super(npc)


func _on_desk(by: Player) -> void:
	match _step:
		Step.SIT:
			_sit()
		Step.TURN:
			_turn(by)
		Step.ANSWER:
			_flash()


func _ready_to_greet() -> void:
	_step = Step.GREET
	_desk.enabled = false
	var abel := piece("Abel") as Npc
	Story.set_objective(
		Objective.new(TAKE_THE_EXAM, "Pegue a prova com o professor Abel.").at(abel.position_m())
	)


# A conversa com o professor, uma fala por vez e no ritmo do jogador. No fim, a Lia sai
# para o laboratório e o controle volta enquanto ela anda.
func _greet() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	await talk(ABEL_DIALOGUE)
	Story.state.set_flag(GOT_EXAM_FLAG)
	Story.state.meet(&"lia", "Lia")
	_lia_left(true)
	_ready_to_sit()
	cutscene.set_control(true)


# A Lia vai para o laboratório ao lado (é lá que ela fica presa na cena 4), e a porta da
# sala fecha: a prova vai começar. `walking`: ela anda até a porta; senão, já foi.
func _lia_left(walking: bool) -> void:
	var lia := piece("Lia") as Npc
	lia.set_talkable(false)
	(piece("Abel") as Npc).set_talkable(false)
	var door := piece("Porta") as Exit
	door.locked = true
	door.locked_comment = "Agora não. A prova vai começar."
	if walking:
		lia.walk_to(DOOR).connect(_hide_lia, CONNECT_ONE_SHOT)
	else:
		_hide_lia()


func _hide_lia() -> void:
	(piece("Lia") as Npc).visible = false


func _ready_to_sit() -> void:
	_step = Step.SIT
	_desk.enabled = true
	_desk.prompt = "Sentar"
	Story.set_objective(
		Objective.new(TAKE_THE_EXAM, "Sente na sua carteira, ao lado do Caio.").at(SEAT)
	)


# Sentar: o Caio diz quem é a Lia; depois o professor manda virar.
func _sit() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	player.global_position = SEAT * GameConfig.PX_PER_M
	player.reset_physics_interpolation()
	Story.state.set_flag(SAT_FLAG)
	var caio := party.member(CAIO)
	if caio != null:
		await _line(caio, CAIO_POINTS)
	await _line(piece("Abel") as Node2D, ABEL_GO)
	_ready_to_turn()
	cutscene.set_control(true)


func _ready_to_turn() -> void:
	_step = Step.TURN
	_desk.enabled = true
	_desk.prompt = "Virar a prova"
	Story.set_objective(Objective.new(TAKE_THE_EXAM, "Vire a prova.").at(SEAT))


# Virar a prova mostra a questão; logo depois vêm os sinais, sem controle.
func _turn(by: Player) -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	await _line(by, QUESTION)
	await _omens()
	_desk.prompt = "Responder"
	_step = Step.ANSWER
	Story.set_objective(Objective.new(TAKE_THE_EXAM, "Responda a questão 1.").at(SEAT))
	cutscene.set_control(true)


# Os sinais antes do clarão, um de cada vez: o alerta no celular, o professor, a luz que
# muda (sem texto) e o tremor.
func _omens() -> void:
	var reader := piece(ALERT_READER) as Node2D
	if reader != null:
		await _line(reader, ALERT_TEXT)
	await _line(piece("Abel") as Node2D, ABEL_PHONES)
	var light := piece("Luz") as CanvasModulate
	if light != null:
		create_tween().tween_property(light, "color", STRANGE_LIGHT, LIGHT_TIME)
	await cutscene.wait(LIGHT_TIME)
	camera.shake(TREMOR_SHAKE)
	var caio := party.member(CAIO)
	if caio != null:
		await _line(caio, CAIO_TREMOR)
	else:
		await cutscene.wait(MIN_LINE_SECONDS)
	Story.state.set_flag(OMENS_FLAG)


# Uma fala sozinha na tela: o balão some antes da próxima aparecer.
func _line(speaker: Node2D, text: String) -> void:
	if speaker == null:
		return
	var seconds := line_seconds(text)
	SpeechBubble.say_on(speaker, text, seconds)
	await cutscene.wait(seconds + LINE_GAP)


# A sala fica branca. A cena 4 começa no mesmo branco.
func _flash() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	await cutscene.fade_out(FLASH_TIME, Color.WHITE)
	await cutscene.wait(FLASH_HOLD)
	_on_travel_requested(NEXT_PLACE, EntryPoint.START)
