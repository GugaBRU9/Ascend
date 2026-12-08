extends GameLevel
## Cena 4: a queda, às 10h02. Ensina a esquiva e o resgate.
##
## Depois do clarão, o protagonista acorda na sala destruída, e a cantina explode no
## térreo. O professor Abel está preso sob uma viga; a Lia, presa no laboratório com
## fumaça. O protagonista faz um resgate e o Caio faz o outro; o pé de cabra, se o
## protagonista o pegou no corredor, fica com quem ele decidir. Quem resgata sem ele se
## machuca. Descer pela escada principal antes de ajudar alguém é sair sozinho.
##
## Com o grupo junto, o Renan vira o primeiro infectado. O corredor desaba em etapas até a
## escada de incêndio, onde o professor decide ficar e travar a porta.

enum Rescue { NONE, ABEL, LIA }

const TITLE: String = "Dia 0, 10h02"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const LEAVE: StringName = &"sair_do_predio"
const HELP: StringName = &"ajudar_alguem"
const FLEE: StringName = &"fugir_pela_escada_de_incendio"
const ARRIVED_MILESTONE: StringName = &"marco_clarao"
const RESCUE_MILESTONE: StringName = &"marco_resgate"
const DECISION_MILESTONE: StringName = &"marco_professor_ficou"
const CROWBAR_FLAG: StringName = &"pegou_pe_de_cabra"
const KEPT_FLAG: StringName = &"ficou_com_pe_de_cabra"
const RESCUED_ABEL_FLAG: StringName = &"resgatou_abel"
const RESCUED_LIA_FLAG: StringName = &"resgatou_lia"
const ALONE_FLAG: StringName = &"saiu_sozinho"
const LOOKED_BACK_FLAG: StringName = &"olhou_para_tras"
## A confiança da Lia vai para quem abriu a porta dela; quem sai sozinho perde a dos dois.
const LIA_DOOR_TRUST: int = 2
const ALONE_TRUST: int = -3
const SURVIVOR_CAIO: String = "Caio"
const EXPLOSION_SHAKE: float = 0.6
## Onde o Renan e a menina viram infectados, e onde a escada principal fica tomada.
const RENAN_AT := Vector2(10.0, 6.9)
const GIRL_AT := Vector2(11.0, 7.2)
const STAIRS_CROWD: Array[Vector2] = [Vector2(1.2, 11.2), Vector2(1.0, 13.0)]
const DOOR_SPOT := Vector2(28.8, 12.2)
## A partir de quantos metros o professor é trazido para junto da porta.
const ABEL_CATCH_UP_M: float = 3.0
const LOOK_BACK_TEXT: String = (
	"O professor, de olhos fechados, com as costas contra a porta." + " Ela pula a cada batida."
)

var _rescue: Rescue = Rescue.NONE
var _busy: bool = false


func _setup() -> void:
	(piece("PeDeCabra") as Interactable).interacted.connect(_on_crowbar)
	(piece("PortaDoLab") as Interactable).interacted.connect(_on_lab_door)
	(piece("EscadaPrincipal") as Interactable).interacted.connect(_on_main_stairs)
	(piece("OlharParaTras") as Interactable).interacted.connect(_on_look_back)
	(piece("Desabamento1") as TriggerZone).entered.connect(_on_collapse_1)
	(piece("Desabamento2") as TriggerZone).entered.connect(_on_collapse_2)
	(piece("EscadaTomada") as TriggerZone).entered.connect(_on_stairs_taken)
	(piece("PortaCortaFogoZona") as TriggerZone).entered.connect(_on_fire_door)


func _start() -> void:
	if Story.state.has_flag(CROWBAR_FLAG):
		remove_piece(piece("PeDeCabra"))
	if Story.state.has_flag(DECISION_MILESTONE):
		_after_rescue(false)
		_after_decision()
	elif Story.state.has_flag(RESCUE_MILESTONE):
		_after_rescue(false)
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	Story.set_objective(Objective.new(LEAVE, "Saia do prédio."))
	Story.reach_milestone(ARRIVED_MILESTONE)
	_play_opening()


## Quem o protagonista resgatou nesta cena (NONE antes do resgate).
func rescue() -> Rescue:
	return _rescue


## Gancho do resgate, para os testes: resgata `target` sem passar pela conversa.
func rescue_now(target: Rescue) -> void:
	await _do_rescue(target)


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover(Color.WHITE)
	await cutscene.wait(1.0)
	cutscene.cover(Color.BLACK)
	await cutscene.wait(1.2)
	cutscene.show_title(TITLE, "Um apito no ouvido. As janelas não existem mais.")
	await cutscene.wait(1.6)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Tu tá vivo? Fala que tá vivo.")
	await cutscene.wait(2.2)
	camera.shake(EXPLOSION_SHAKE)
	noise.emit_noise(Vector2(7.0, 12.0), 30.0)
	Notices.post("A cantina explodiu no térreo. O prédio está desabando.")
	cutscene.set_control(true)
	(piece("Abel") as Npc).say("Me ajuda aqui. Acho que quebrou.")
	await cutscene.wait(3.0)
	SpeechBubble.say_on(
		piece("PortaDoLab") as Node2D, "Socorro! A porta não abre! Tem fumaça aqui!"
	)
	# A escolha vira objetivo: a escada principal é sair sozinho, e nada mais dizia isso.
	if _rescue == Rescue.NONE:
		Story.set_objective(Objective.new(HELP, "O professor e a Lia pedem ajuda. Ajude um deles."))


func _on_npc_talked(npc: Npc) -> void:
	if npc.npc_id == &"abel" and _rescue == Rescue.NONE:
		_do_rescue(Rescue.ABEL)
	else:
		super(npc)


func _on_lab_door(_by: Player) -> void:
	if _rescue == Rescue.NONE:
		_do_rescue(Rescue.LIA)


func _on_crowbar(by: Player) -> void:
	Story.state.set_flag(CROWBAR_FLAG)
	SpeechBubble.say_on(by, "Um pé de cabra... Pode servir.")
	remove_piece(piece("PeDeCabra"))


# O protagonista faz um resgate, e o Caio faz o outro. Quem resgata sem o pé de cabra se
# machuca: na viga, distende as costas; na porta, corta a mão.
func _do_rescue(target: Rescue) -> void:
	if _busy or _rescue != Rescue.NONE:
		return
	_busy = true
	var caio := party.member(CAIO)
	if Story.state.has_flag(CROWBAR_FLAG):
		await talk("pe_de_cabra")
	elif caio != null:
		SpeechBubble.say_on(caio, "Pego o pé de cabra no corredor. Vai!")
	var kept := Story.state.has_flag(KEPT_FLAG)
	cutscene.set_control(false)
	await cutscene.fade_out(0.5)
	_rescue = target
	var mine := Injury.Kind.STRAINED_BACK if target == Rescue.ABEL else Injury.Kind.CUT
	var caios := Injury.Kind.CUT if target == Rescue.ABEL else Injury.Kind.STRAINED_BACK
	if not kept:
		_hurt(player.survivor, Player.SURVIVOR_NAME, mine)
	elif caio != null:
		_hurt(caio.survivor, SURVIVOR_CAIO, caios)
	if target == Rescue.ABEL:
		Story.state.set_flag(RESCUED_ABEL_FLAG)
	else:
		Story.state.set_flag(RESCUED_LIA_FLAG)
		Story.state.add_trust(LIA, LIA_DOOR_TRUST)
	_after_rescue(true)
	await cutscene.fade_in(0.5)
	await _first_infected()
	Story.reach_milestone(RESCUE_MILESTONE)
	_busy = false


func _hurt(survivor: Survivor, person: String, kind: Injury.Kind) -> void:
	if survivor.injuries.add(kind):
		Notices.post(Injury.notice(person, kind))


# O grupo junto: a Lia entra no grupo e o professor vai apoiado em quem o tirou. Liga as
# quedas do corredor e fecha a escada principal.
func _after_rescue(fresh: bool) -> void:
	if fresh:
		_rescue = Rescue.ABEL if Story.state.has_flag(RESCUED_ABEL_FLAG) else Rescue.LIA
	elif Story.state.has_flag(RESCUED_ABEL_FLAG):
		_rescue = Rescue.ABEL
	else:
		_rescue = Rescue.LIA
	var lia := join_party(LIA)
	if lia != null and fresh:
		lia.global_position = (piece("PortaDoLab") as Node2D).global_position
		lia.reset_physics_interpolation()
	var abel := piece("Abel") as Npc
	abel.set_talkable(false)
	var caio := party.member(CAIO)
	var helper: Node2D = player if _rescue == Rescue.ABEL or caio == null else caio
	abel.follow(helper, 0.9)
	(piece("Viga") as Node2D).position.y -= 0.6 * GameConfig.PX_PER_M
	for zone: String in ["Desabamento1", "Desabamento2", "EscadaTomada", "PortaCortaFogoZona"]:
		(piece(zone) as TriggerZone).armed = true
	Story.set_objective(
		Objective.new(FLEE, "Fuja pela escada de incêndio, no fim do corredor.").at(DOOR_SPOT)
	)
	for spot: Vector2 in STAIRS_CROWD:
		enemies.spawn(common_infected, spot)


# Sem controle: o Renan, de pé no meio da sala, vira o primeiro infectado e morde a menina
# que tentava ajudá-lo. O professor grita para correr.
func _first_infected() -> void:
	cutscene.set_control(false)
	var renan := piece("Renan") as Npc
	var girl := piece("Menina") as Npc
	renan.visible = true
	girl.visible = true
	girl.say("Renan? Tá tudo bem?")
	await cutscene.wait(1.6)
	renan.color = Color("6f8597")
	renan.say("(Tosse. A pele fica cinza-azulada, os olhos leitosos.)")
	await cutscene.wait(1.8)
	girl.say("Ai! Me solta!")
	await cutscene.wait(0.8)
	remove_piece(renan)
	remove_piece(girl)
	enemies.spawn(common_infected, RENAN_AT)
	enemies.spawn(common_infected, GIRL_AT)
	(piece("Abel") as Npc).say("Corre!")
	Notices.post("Esquive dos pedaços do teto que caem.")
	cutscene.set_control(true)


func _on_collapse_1(_by: Player) -> void:
	(piece("Teto1") as FallingDebris).drop()


func _on_collapse_2(_by: Player) -> void:
	(piece("Teto2") as FallingDebris).drop()
	(piece("Teto3") as FallingDebris).drop()
	await cutscene.wait(1.4)
	(piece("Teto4") as FallingDebris).drop()


func _on_stairs_taken(_by: Player) -> void:
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Escada de incêndio! No fim do corredor!")


# Antes de ajudar alguém, a escada principal é sair sozinho. Depois, ela está tomada.
func _on_main_stairs(by: Player) -> void:
	if _rescue != Rescue.NONE or _busy:
		SpeechBubble.say_on(by, "Tomada. Por aqui não dá.")
		return
	_busy = true
	cutscene.set_control(false)
	SpeechBubble.say_on(by, "Desculpa...")
	Story.state.set_flag(ALONE_FLAG)
	Story.state.add_trust(CAIO, ALONE_TRUST)
	Story.state.add_trust(LIA, ALONE_TRUST)
	# O Caio fica para trás: ele só consegue tirar um, e escolhe a Lia.
	party.remove_companion(CAIO)
	Story.state.clear_flag(PARTY_FLAGS[CAIO] as StringName)
	await cutscene.wait(1.4)
	go_to(&"estacionamento", &"escada_principal")


# Na porta corta-fogo, o professor decide ficar. A decisão é dele.
func _on_fire_door(_by: Player) -> void:
	if Story.state.has_flag(DECISION_MILESTONE):
		return
	cutscene.set_control(false)
	var abel := piece("Abel") as Npc
	var seat := DOOR_SPOT + Vector2(0.6, 0.0)
	# Quem ficou para trás (o professor anda devagar) chega junto do grupo.
	if abel.position_m().distance_to(seat) > ABEL_CATCH_UP_M:
		abel.global_position = (seat - Vector2(ABEL_CATCH_UP_M, 0.0)) * GameConfig.PX_PER_M
	await abel.walk_to(seat)
	await talk("abel_fica")
	_after_decision()
	Story.reach_milestone(DECISION_MILESTONE)
	cutscene.set_control(true)


func _after_decision() -> void:
	var abel := piece("Abel") as Npc
	abel.stop_following()
	abel.global_position = (DOOR_SPOT + Vector2(0.6, 0.0)) * GameConfig.PX_PER_M
	abel.dialogue = ""
	abel.comment = "Faz a conta."
	abel.speaks_comment = true
	abel.set_talkable(true)
	(piece("EscadaDeIncendio") as Exit).locked = false
	(piece("OlharParaTras") as Interactable).enabled = true
	Story.set_objective(Objective.new(LEAVE, "Desça pela escada de incêndio.").at(DOOR_SPOT))


func _on_look_back(by: Player) -> void:
	Story.state.set_flag(LOOKED_BACK_FLAG)
	SpeechBubble.say_on(by, LOOK_BACK_TEXT, 5.0)
