extends GameLevel
## Cena 2, parte 2: a calçada em frente ao prédio. O Pipoca vem abanando o rabo; no ponto,
## uma senhora e um garoto esperam. Chegar ao ponto faz o ônibus vir e traz o primeiro
## sinal estranho do dia: a senhora viu um brilho no céu de madrugada. Interagir com o
## ônibus embarca o protagonista e encerra a cena.

const NEXT_PLACE: StringName = &"instituto"
const BOARD: StringName = &"embarcar"
const GO_TO_STOP: StringName = &"ir_ao_ponto"
const BOARDED_FLAG: StringName = &"pegou_onibus"
## Quanto o ônibus demora depois de o protagonista chegar ao ponto, em segundos.
const BUS_DELAY: float = 2.5
const BUS_DRIVE_TIME: float = 3.0
## Onde o ônibus para, em metros (o centro dele).
const BUS_STOP_X_M: float = 22.0
## O primeiro sinal: a conversa do ponto sobre o brilho da madrugada, quem fala cada fala
## e a espera antes dela, em segundos.
const SKY_LINES: Array[String] = [
	"Viu o clarão no céu, de madrugada? Parecia dia.",
	"(Tira um fone.) Vi no grupo. Disseram que é meteoro. Que passa longe.",
]
const SKY_SPEAKERS: Array[String] = ["Senhora", "Garoto"]
const SKY_DELAY: float = 0.4

var _bus: Node2D
var _board: Interactable
var _bus_called: bool = false
var _boarding: bool = false


func _setup() -> void:
	_bus = piece("Onibus") as Node2D
	_board = piece("Embarcar") as Interactable
	_board.enabled = false
	_board.interacted.connect(_on_board)
	(piece("PontoDeOnibus") as TriggerZone).entered.connect(_on_stop_reached)


# O objetivo leva ao ponto: é chegar nele que faz o ônibus vir.
func _start() -> void:
	var stop := piece("PontoDeOnibus") as Node2D
	if stop != null and not Story.state.has_flag(BOARDED_FLAG):
		var target := stop.global_position / GameConfig.PX_PER_M
		Story.set_objective(Objective.new(GO_TO_STOP, "Vá até o ponto de ônibus.").at(target))


## Diz se o ônibus já está parado no ponto, esperando.
func bus_waiting() -> bool:
	return _board.enabled


func _on_stop_reached(_by: Player) -> void:
	if _bus_called:
		return
	_bus_called = true
	await _talk_about_the_sky()
	await cutscene.wait(BUS_DELAY)
	var drive := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	drive.tween_property(_bus, "position:x", BUS_STOP_X_M * GameConfig.PX_PER_M, BUS_DRIVE_TIME)
	await drive.finished
	_board.enabled = true
	say([line("", "(O ônibus chega, lotado.)")])
	var target := _board.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(BOARD, "Embarque no ônibus.").at(target))


# A senhora puxa o assunto do brilho no céu; o garoto tira o fone para responder.
func _talk_about_the_sky() -> void:
	await cutscene.wait(SKY_DELAY)
	var talk_lines: Array[DialogueLine] = []
	for index: int in SKY_LINES.size():
		var speaker := piece(SKY_SPEAKERS[index]) as Npc
		if speaker != null:
			talk_lines.append(line(speaker.display_name, SKY_LINES[index]))
	await say(talk_lines)


func _on_board(_by: Player) -> void:
	if _boarding:
		return
	_boarding = true
	Story.state.set_flag(BOARDED_FLAG)
	if Places.has(NEXT_PLACE):
		go_to(NEXT_PLACE)
		return
	end_of_stretch(String(NEXT_PLACE))
