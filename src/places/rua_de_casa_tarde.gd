extends GameLevel
## Cena 7, parte 2: a rua do protagonista, à tarde.
##
## O Pipoca está parado na frente do prédio, de costas. Chamar o nome dele faz ele virar; se
## ninguém chamar, ele vira sozinho quando o grupo passa perto. É uma perseguição: ele é
## mais rápido que qualquer um, e o objetivo é chegar ao portão, que tranca atrás do grupo.

const REACH_GATE: StringName = &"chegar_ao_portao"
const ARRIVED_MILESTONE: StringName = &"marco_rua_de_casa_tarde"
const CALLED_FLAG: StringName = &"chamou_o_pipoca"
const NEXT_PLACE: StringName = &"predio_tarde"
const NEXT_ENTRY: StringName = &"escada"
const CAIO: StringName = &"caio"
const TURN_DELAY: float = 1.0

var _dog: Infected
var _turned: bool = false
var _locking: bool = false


func _setup() -> void:
	(piece("PertoDoPipoca") as TriggerZone).entered.connect(_on_near_dog)
	(piece("Portao") as Interactable).interacted.connect(_on_gate)


func _start() -> void:
	var gate := piece("Portao") as Node2D
	Story.set_objective(
		Objective.new(REACH_GATE, "Chegue ao portão do prédio.").at(
			gate.global_position / GameConfig.PX_PER_M
		)
	)
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)


## O Pipoca infectado, depois que ele vira (nulo antes).
func dog() -> Infected:
	return _dog


func has_turned() -> bool:
	return _turned


func _on_npc_talked(npc: Npc) -> void:
	if npc.npc_id == &"pipoca":
		Story.state.set_flag(CALLED_FLAG)
		_turn()
		return
	super._on_npc_talked(npc)


func _on_near_dog(_by: Player) -> void:
	_turn()


# Ele vira: o pelo coberto de pó, a pele cinza, os olhos leitosos. Abaixa a cabeça e
# mostra os dentes.
func _turn() -> void:
	if _turned:
		return
	_turned = true
	var pipoca := piece("Pipoca") as Npc
	if pipoca == null:
		return
	pipoca.set_talkable(false)
	pipoca.say("(Vira. O pelo coberto de pó, a pele cinza, os olhos leitosos.)")
	await cutscene.wait(TURN_DELAY)
	if not is_instance_valid(pipoca):
		return
	_dog = turn_infected(pipoca, infected_dog)
	noise.emit_noise(player.position_m(), 14.0)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "O PORTÃO! CORRE!")
	Story.set_objective(Objective.new(REACH_GATE, "Corra até o portão!").at(_gate_m()))


# Interagir tranca o portão atrás do grupo; o Pipoca se joga contra a grade.
func _on_gate(_by: Player) -> void:
	if _locking:
		return
	_locking = true
	cutscene.set_control(false)
	var gate := piece("Portao") as Node2D
	SpeechBubble.say_on(gate, "(O portão bate. A tranca gira.)", 1.8)
	await cutscene.wait(1.0)
	if _turned:
		SpeechBubble.say_on(gate, "(O Pipoca se joga contra a grade, rosnando.)", 2.4)
		camera.shake(DEBRIS_SHAKE)
		await cutscene.wait(1.6)
	_on_travel_requested(NEXT_PLACE, NEXT_ENTRY)


func _gate_m() -> Vector2:
	return (piece("Portao") as Node2D).global_position / GameConfig.PX_PER_M
