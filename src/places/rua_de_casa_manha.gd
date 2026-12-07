extends GameLevel
## Cena 9, parte 2: a rua de casa no amanhecer do dia 1. Furtividade com o que foi
## aprendido na cena 7.
##
## Três infectados andam sem rumo perto do ponto de ônibus. Um carro ainda pega fogo,
## devagar. Um corpo de pijama está de bruços no meio da rua, e o grupo atravessa pelo outro
## lado. O Pipoca não está no portão.

const PHARMACY: StringName = &"buscar_remedios"
const ARRIVED_MILESTONE: StringName = &"marco_rua_dia_1"
const CAIO: StringName = &"caio"
## Os três perto do ponto de ônibus, que andam sem rumo.
const BUS_STOP_WANDERERS: Array[Vector2] = [
	Vector2(20.5, 3.0), Vector2(22.8, 2.6), Vector2(24.2, 4.0)
]
const FIRE_DIM := Color(1.0, 0.82, 0.7)

var _wanderers: InfectedGroup = InfectedGroup.new()
var _warned: bool = false


func _setup() -> void:
	(piece("Saida") as TriggerZone).entered.connect(_on_leaving_the_gate)


func _start() -> void:
	for spot: Vector2 in BUS_STOP_WANDERERS:
		_wanderers.add(enemies.spawn(common_infected, spot))
	_flicker()
	var pharmacy := piece("Farmacia") as Node2D
	Story.set_objective(
		Objective.new(PHARMACY, "Chegue à farmácia sem ser visto. Pelo outro lado da rua.").at(
			pharmacy.global_position / GameConfig.PX_PER_M
		)
	)
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)


## Os três que andam perto do ponto de ônibus.
func wanderers() -> InfectedGroup:
	return _wanderers


# O fogo do carro tremula, devagar.
func _flicker() -> void:
	var fire := piece("Fogo") as CanvasItem
	if fire == null:
		return
	var tween := create_tween().set_loops()
	tween.tween_property(fire, "modulate", FIRE_DIM, 0.7)
	tween.tween_property(fire, "modulate", Color.WHITE, 0.9)


func _on_leaving_the_gate(_by: Player) -> void:
	if _warned:
		return
	_warned = true
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Três no ponto. Pelo outro lado, abaixado.", 3.0)
	var gamepad := InputDevice.is_gamepad()
	Notices.post(InputPrompts.hint(InputScheme.CROUCH, "agachar", gamepad))
