extends GameLevel
## Cena 3, parte 2: a sala de prova. O professor Abel, a Lia na primeira fila, o Renan
## dormindo. Ensina o companheiro que segue e fala (o Caio senta ao lado e comenta).
##
## Sentar apresenta a Lia (o Caio aponta; o professor a manda buscar a segunda via das
## provas no laboratório ao lado) e dá ao professor uma fala que o torna gente. A prova
## chega virada para baixo. Virar a prova começa a rampa antes do clarão: os celulares
## vibram com um alerta, o professor manda desligar, a luz da janela muda e o chão treme de
## leve. Só então o jogador responde, e a sala fica branca: é o clarão, o fim da cena.

enum Step { SIT, TURN, ANSWER, BUSY }

const TAKE_THE_EXAM: StringName = &"fazer_a_prova"
const SAT_FLAG: StringName = &"sentou_na_prova"
## O marco de quem já viu a rampa (os celulares, a luz, o tremor).
const OMENS_FLAG: StringName = &"viu_os_sinais"
const NEXT_PLACE: StringName = &"instituto_queda"
const CAIO: StringName = &"caio"
## A carteira do protagonista e a do Caio, ao lado, em metros.
const SEAT := Vector2(8.5, 6.6)
const CAIO_SEAT := Vector2(11.0, 6.6)
const DOOR := Vector2(1.5, 9.0)
const QUESTION: String = "Questão 1. Uma esfera condutora de raio R..."
const CAIO_POINTS: String = "A da primeira fila é a Lia. Caloura. Gabaritou a primeira prova."
const ABEL_CALLS: String = "Lia, busca a segunda via das provas no laboratório ao lado, por favor."
const LIA_ANSWERS: String = "Já vou, professor. (Ela alinha as três canetas antes de sair.)"
const ABEL_HUMAN: String = "Trinta e um anos dando essa prova. E eu ainda durmo mal na véspera."
const ABEL_RULE: String = "A prova vai virada pra baixo. Ninguém desvira antes da hora."
## A rampa antes do clarão: quem vibra, o alerta lido em voz alta e o que muda na sala.
const BUZZING: Array[String] = ["Estudante0", "Estudante2", "Estudante3", "Renan"]
const BUZZ_TEXT: String = "Bzzz."
const ALERT_READER: String = "Estudante1"
const ALERT_TEXT: String = 'Alerta da Defesa Civil: "evento astronômico, fiquem em local fechado"?'
const ABEL_PHONES: String = "Celular desligado, gente. Vale ponto."
const LIGHT_TEXT: String = "(A luz da janela muda. Fica amarela. Depois, branca demais.)"
const TREMOR_TEXT: String = "(O chão treme de leve. As canetas rolam nas carteiras.)"
const CAIO_TREMOR: String = "Que isso?"
const STRANGE_LIGHT := Color(1.0, 0.9, 0.7)
const LIGHT_TIME: float = 2.0
## Tremor da câmera na rampa, em metros: leve, bem menor que o da queda.
const TREMOR_SHAKE: float = 0.14
const FLASH_TIME: float = 1.4
const FLASH_HOLD: float = 0.8

var _step: Step = Step.SIT
var _desk: Interactable


func _setup() -> void:
	_desk = piece("MinhaCarteira") as Interactable
	_desk.interacted.connect(_on_desk)


func _start() -> void:
	var caio := party.member(CAIO)
	if caio != null:
		caio.guide_to(CAIO_SEAT)
	var target := SEAT
	Story.set_objective(Objective.new(TAKE_THE_EXAM, "Sente na sua carteira.").at(target))
	if Story.state.has_flag(SAT_FLAG):
		_lia_gone()
		_ready_to_turn()


## O passo da prova em que a cena está.
func step() -> Step:
	return _step


func _companion_dialogue(companion_id: StringName) -> String:
	return "caio_sala" if companion_id == CAIO else ""


func _on_desk(by: Player) -> void:
	match _step:
		Step.SIT:
			_sit()
		Step.TURN:
			_turn(by)
		Step.ANSWER:
			_flash()


# Sentar: o Caio aponta a Lia, o professor a chama pelo nome e ela sai; depois, o professor
# fala de si e da prova.
func _sit() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	player.global_position = SEAT * GameConfig.PX_PER_M
	player.reset_physics_interpolation()
	Story.state.set_flag(SAT_FLAG)
	var abel := piece("Abel") as Npc
	var lia := piece("Lia") as Npc
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, CAIO_POINTS, 3.0)
		await cutscene.wait(3.0)
	abel.say(ABEL_CALLS)
	await cutscene.wait(2.4)
	lia.say(LIA_ANSWERS)
	await cutscene.wait(1.2)
	await lia.walk_to(DOOR)
	_lia_gone()
	abel.say(ABEL_HUMAN)
	await cutscene.wait(3.0)
	abel.say(ABEL_RULE)
	await cutscene.wait(1.2)
	_ready_to_turn()
	cutscene.set_control(true)


func _lia_gone() -> void:
	var lia := piece("Lia") as Npc
	lia.visible = false
	lia.set_talkable(false)
	var door := piece("Porta") as Exit
	door.locked = true
	door.locked_comment = "Agora não. A prova vai começar."


func _ready_to_turn() -> void:
	_desk.prompt = "Virar a prova"
	_step = Step.TURN
	Story.set_objective(Objective.new(TAKE_THE_EXAM, "Faça a prova.").at(SEAT))


# Virar a prova mostra a questão; logo depois vem a rampa, sem controle.
func _turn(by: Player) -> void:
	_step = Step.BUSY
	SpeechBubble.say_on(by, QUESTION, 4.0)
	await _omens()
	_desk.prompt = "Responder"
	_step = Step.ANSWER


# Os sinais antes do clarão: os celulares, o alerta, o professor, a luz e o tremor.
func _omens() -> void:
	cutscene.set_control(false)
	await cutscene.wait(2.0)
	for speaker_name: String in BUZZING:
		var speaker := piece(speaker_name) as Node2D
		if speaker != null:
			SpeechBubble.say_on(speaker, BUZZ_TEXT, 1.6)
	await cutscene.wait(1.2)
	var reader := piece(ALERT_READER) as Npc
	if reader != null:
		reader.say(ALERT_TEXT)
	await cutscene.wait(2.6)
	(piece("Abel") as Npc).say(ABEL_PHONES)
	await cutscene.wait(2.2)
	var light := piece("Luz") as CanvasModulate
	if light != null:
		create_tween().tween_property(light, "color", STRANGE_LIGHT, LIGHT_TIME)
	SpeechBubble.say_on(player, LIGHT_TEXT, 3.0)
	await cutscene.wait(2.6)
	camera.shake(TREMOR_SHAKE)
	SpeechBubble.say_on(player, TREMOR_TEXT, 2.8)
	var caio := party.member(CAIO)
	if caio != null:
		await cutscene.wait(1.0)
		SpeechBubble.say_on(caio, CAIO_TREMOR, 2.0)
	await cutscene.wait(1.4)
	Story.state.set_flag(OMENS_FLAG)
	cutscene.set_control(true)


# A sala fica branca. A cena 4 começa no mesmo branco.
func _flash() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	await cutscene.fade_out(FLASH_TIME, Color.WHITE)
	await cutscene.wait(FLASH_HOLD)
	_on_travel_requested(NEXT_PLACE, EntryPoint.START)
