extends GameLevel
## Cena 2, parte 2: a calçada em frente ao prédio. O Pipoca vem abanando o rabo; no ponto,
## uma senhora e um garoto esperam. Chegar ao ponto faz o ônibus vir; Interagir com ele
## embarca o protagonista e encerra a cena.
##
## Enquanto o instituto (cena 3) não existe, embarcar fecha o trecho jogável com um aviso.

const NEXT_PLACE: StringName = &"instituto"
const BOARD: StringName = &"embarcar"
const GO_TO_STOP: StringName = &"ir_ao_ponto"
const BOARDED_FLAG: StringName = &"pegou_onibus"
## Quanto o ônibus demora depois de o protagonista chegar ao ponto, em segundos.
const BUS_DELAY: float = 2.5
const BUS_DRIVE_TIME: float = 3.0
## Onde o ônibus para, em metros (o centro dele).
const BUS_STOP_X_M: float = 22.0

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
	await cutscene.wait(BUS_DELAY)
	var drive := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	drive.tween_property(_bus, "position:x", BUS_STOP_X_M * GameConfig.PX_PER_M, BUS_DRIVE_TIME)
	await drive.finished
	_board.enabled = true
	Notices.post("O ônibus chegou, lotado.")
	var target := _board.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(BOARD, "Embarque no ônibus.").at(target))


func _on_board(_by: Player) -> void:
	if _boarding:
		return
	_boarding = true
	Story.state.set_flag(BOARDED_FLAG)
	if Places.has(NEXT_PLACE):
		go_to(NEXT_PLACE)
		return
	end_of_stretch(String(NEXT_PLACE))
