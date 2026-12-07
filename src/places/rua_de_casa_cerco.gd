extends GameLevel
## Cena 10, parte 1: contra o fluxo. Os tiros acordaram o bairro, e a rua de casa está
## cheia de infectados correndo na direção da farmácia. O grupo passa colado aos muros, no
## sentido contrário, tão perto que dá para ouvir a respiração deles. Qualquer corrida ou
## barulho faz o bando virar para o grupo. O portão do prédio está aberto.
##
## O fluxo é contínuo: um infectado entra pela esquerda a cada tanto, puxado pelos tiros da
## farmácia (à direita), e sai de cena ao chegar lá.

const GO_HOME: StringName = &"voltar_para_casa"
const ARRIVED_MILESTONE: StringName = &"marco_contra_o_fluxo"
const CAIO: StringName = &"caio"
## Por onde o fluxo entra e onde ele sai de cena, em metros.
const FLOW_START_X: float = 0.8
const FLOW_END_X: float = 29.5
const FLOW_LANE_TOP: float = 5.8
const FLOW_LANE_BOTTOM: float = 9.2
const FLOW_INTERVAL: float = 1.3
const FLOW_MAX: int = 14
## Os que já estão na rua quando o grupo chega.
const FIRST_WAVE: int = 6
## A respiração molhada, ouvida a esta distância de um deles.
const BREATH_RADIUS_M: float = 3.5
const BREATH_LINE: String = "(Um som molhado, como alguém respirando por um pano encharcado.)"

var _flow: InfectedGroup = InfectedGroup.new()
var _flow_timer: Timer
var _rng := RandomNumberGenerator.new()
var _heard_breath: bool = false


func _setup() -> void:
	var shots := piece("Tiros") as NoiseSource
	shots.interactable.enabled = false
	shots.finished.connect(shots.activate)
	_flow_timer = Timer.new()
	_flow_timer.wait_time = FLOW_INTERVAL
	_flow_timer.timeout.connect(_on_flow_tick)
	add_child(_flow_timer)


func _start() -> void:
	_rng.seed = 2026
	for index: int in FIRST_WAVE:
		var x := lerpf(4.0, 26.0, float(index) / float(FIRST_WAVE - 1))
		_spawn_runner(x)
	(piece("Tiros") as NoiseSource).activate()
	_flow_timer.start()
	var gate := piece("Portao") as Node2D
	Story.set_objective(
		Objective.new(GO_HOME, "Volte para o prédio. Colado aos muros, contra o fluxo.").at(
			gate.global_position / GameConfig.PX_PER_M
		)
	)
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	Story.reach_milestone(ARRIVED_MILESTONE)
	var caio := party.member(CAIO)
	SpeechBubble.say_on(
		caio if caio != null else player, "Os tiros. Tão indo todos pra lá. Encosta no muro.", 3.5
	)
	Notices.post(InputPrompts.hint(InputScheme.CROUCH, "agachar", InputDevice.is_gamepad()))


## Os infectados do fluxo que ainda estão na rua.
func flow() -> InfectedGroup:
	return _flow


# Um novo entra pela esquerda; quem chegou à farmácia sai de cena.
func _on_flow_tick() -> void:
	for infected: Infected in _flow.members():
		if infected.position_m().x >= FLOW_END_X and not infected.brain.is_hunting():
			enemies.release(infected)
	if _flow.alive() < FLOW_MAX:
		_spawn_runner(FLOW_START_X)
	_listen()


func _spawn_runner(x: float) -> void:
	var spot := Vector2(x, _rng.randf_range(FLOW_LANE_TOP, FLOW_LANE_BOTTOM))
	_flow.add(enemies.spawn(common_infected, spot))


# A primeira vez que um passa perto, o protagonista ouve a respiração deles.
func _listen() -> void:
	if _heard_breath:
		return
	var found: Array[Infected] = []
	enemies.infected_near(player.position_m(), BREATH_RADIUS_M, found)
	if found.is_empty():
		return
	_heard_breath = true
	SpeechBubble.say_on(player, BREATH_LINE, 3.5)
