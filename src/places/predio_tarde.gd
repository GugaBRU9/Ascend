extends GameLevel
## Cena 7, parte 3: o corredor do quarto andar, à tarde.
##
## A Dona Zélia está de costas no meio do corredor, de camisola florida, o cabelo cheio de
## pó. Ela vira e vem. Quando o jogador tenta atacar, o ataque não sai: "Eu não consigo." É
## a única luta do prólogo em que o jogo tira o ataque. A Lia pega o extintor, acerta a Dona
## Zélia no peito e a empurra para dentro do apartamento dela; o Caio bate a porta.

const GO_INSIDE: StringName = &"entrar_em_casa"
const ARRIVED_MILESTONE: StringName = &"marco_quarto_andar"
const ZELIA_MILESTONE: StringName = &"marco_dona_zelia"
const LOCKED_FLAG: StringName = &"zelia_trancada"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const EXTINGUISHER := Vector2(14.2, 5.2)
const ZELIA_DOOR := Vector2(10.5, 0.6)
const ZELIA_SPEED: float = 1.3
## Se o jogador não tentar atacar, a Lia age sozinha depois deste tempo, em segundos.
const LIA_DELAY: float = 4.0

var _started: bool = false
var _rescued: bool = false


func _setup() -> void:
	(piece("PertoDaZelia") as TriggerZone).entered.connect(_on_near_zelia)


func _start() -> void:
	if Story.state.has_flag(LOCKED_FLAG):
		remove_piece(piece("Zelia"))
		(piece("PertoDaZelia") as TriggerZone).armed = false
		_point_home()
		return
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
	var door := piece("PortaDoApartamento") as Node2D
	var inside := Objective.new(GO_INSIDE, "Entre em casa.")
	Story.set_objective(inside.at(door.global_position / GameConfig.PX_PER_M) if door else inside)


## Diz se a Dona Zélia já foi trancada no apartamento dela.
func zelia_locked() -> bool:
	return Story.state.has_flag(LOCKED_FLAG)


func _on_near_zelia(_by: Player) -> void:
	if _started:
		return
	_started = true
	player.combat_enabled = false
	var zelia := piece("Zelia") as Npc
	zelia.say("(Vira. A camisola florida, o cabelo cheio de pó.)")
	zelia.walk_to(player.position_m() + Vector2(-0.9, 0.0), ZELIA_SPEED)
	await cutscene.wait(LIA_DELAY)
	_lia_steps_in()


# O ataque não sai diante da Dona Zélia. O GameLevel já liga o ataque recusado a este
# método; fora da cena dela, vale a fala de mão vazia de sempre.
func _on_attack_refused() -> void:
	if not _started or _rescued:
		super()
		return
	SpeechBubble.say_on(player, "Eu não consigo.")
	await cutscene.wait(0.9)
	_lia_steps_in()


func _lia_steps_in() -> void:
	if _rescued:
		return
	_rescued = true
	cutscene.set_control(false)
	var zelia := piece("Zelia") as Npc
	var lia := party.member(LIA)
	if lia != null:
		lia.guide_to(EXTINGUISHER)
		await cutscene.wait(1.0)
		SpeechBubble.say_on(lia, "(Pega o extintor do corredor.)", 1.6)
		lia.guide_to(zelia.position_m() + Vector2(1.0, 0.4))
		await cutscene.wait(1.2)
		SpeechBubble.say_on(lia, "SAI! SAI DAQUI!", 1.8)
	camera.shake(DEBRIS_SHAKE)
	zelia.say("(O extintor acerta o peito. Ela cambaleia para trás.)")
	await zelia.walk_to(ZELIA_DOOR, 2.4)
	zelia.visible = false
	var caio := party.member(CAIO)
	SpeechBubble.say_on(caio if caio != null else player, "(Bate a porta.)", 1.8)
	camera.shake(DEBRIS_SHAKE)
	if lia != null:
		lia.stop_guiding()
	Story.state.set_flag(LOCKED_FLAG)
	player.combat_enabled = can_fight()
	await cutscene.wait(1.2)
	cutscene.set_control(true)
	Story.reach_milestone(ZELIA_MILESTONE)
	_point_home()


func _point_home() -> void:
	var door := piece("PortaDoApartamento") as Node2D
	Story.set_objective(
		Objective.new(GO_INSIDE, "Entre em casa.").at(door.global_position / GameConfig.PX_PER_M)
	)
