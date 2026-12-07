extends GameLevel
## Cena 3, parte 2: a sala de prova. O professor Abel, a Lia na primeira fila, o Renan
## dormindo. Sentar faz o professor mandar a Lia buscar a segunda via das provas no
## laboratório ao lado; a prova chega virada para baixo. Interagir vira a prova, e
## interagir de novo começa a responder: a sala fica branca. É o clarão, o fim da cena.

enum Step { SIT, TURN, ANSWER, BUSY }

const TAKE_THE_EXAM: StringName = &"fazer_a_prova"
const SAT_FLAG: StringName = &"sentou_na_prova"
const NEXT_PLACE: StringName = &"instituto_queda"
const CAIO: StringName = &"caio"
## A carteira do protagonista e a do Caio, ao lado, em metros.
const SEAT := Vector2(8.5, 6.6)
const CAIO_SEAT := Vector2(11.0, 6.6)
const DOOR := Vector2(1.5, 9.0)
const QUESTION: String = "Questão 1. Uma esfera condutora de raio R..."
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
			SpeechBubble.say_on(by, QUESTION, 4.0)
			_desk.prompt = "Responder"
			_step = Step.ANSWER
		Step.ANSWER:
			_flash()


func _sit() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	player.global_position = SEAT * GameConfig.PX_PER_M
	player.reset_physics_interpolation()
	Story.state.set_flag(SAT_FLAG)
	var abel := piece("Abel") as Npc
	var lia := piece("Lia") as Npc
	abel.say("Lia, busca a segunda via das provas no laboratório ao lado, por favor.")
	await cutscene.wait(2.4)
	lia.say("Tá.")
	await lia.walk_to(DOOR)
	_lia_gone()
	abel.say("A prova vai virada pra baixo. Ninguém desvira antes da hora.")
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


# A sala fica branca. A cena 4 começa no mesmo branco.
func _flash() -> void:
	_step = Step.BUSY
	cutscene.set_control(false)
	await cutscene.fade_out(FLASH_TIME, Color.WHITE)
	await cutscene.wait(FLASH_HOLD)
	_on_travel_requested(NEXT_PLACE, EntryPoint.START)
