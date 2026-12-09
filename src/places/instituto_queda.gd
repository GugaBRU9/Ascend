extends GameLevel
## Cena 4: a queda, às 10h02. Ensina a escolha com consequência (4a) e a esquiva (4b).
##
## 4a. Depois do clarão, o protagonista acorda na sala destruída, com um respiro: o Caio o
## ajuda a levantar. A cantina explode no térreo. O professor Abel está preso sob uma viga;
## a Lia, presa no laboratório com fumaça. O Caio pergunta quem cada um tira, numa escolha
## explícita e sem relógio. O protagonista se machuca no resgate que faz (a viga distende
## as costas; a porta corta a mão), e o Caio faz o outro. Com o grupo junto no corredor, o
## Renan vira o primeiro infectado.
##
## 4b. O corredor desaba em etapas até a escada de incêndio. A dica de esquivar, com o
## botão, vem logo antes da primeira sombra, que cai devagar; depois, três em sequência.
## Os infectados vêm por trás. O protagonista está de mão vazia: não ataca. Na porta
## corta-fogo, o professor decide ficar e travar a porta.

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
const RESCUED_ABEL_FLAG: StringName = &"resgatou_abel"
const RESCUED_LIA_FLAG: StringName = &"resgatou_lia"
const LOOKED_BACK_FLAG: StringName = &"olhou_para_tras"
## A escolha do Caio ("Eu pego um, tu pega o outro. Quem?") e as marcas de cada resposta.
const CHOICE_DIALOGUE: String = "quem_ajudar"
const CHOSE_ABEL_FLAG: StringName = &"vai_ajudar_abel"
const CHOSE_LIA_FLAG: StringName = &"vai_ajudar_lia"
## A confiança da Lia vai para quem abriu a porta dela.
const LIA_DOOR_TRUST: int = 2
const EXPLOSION_SHAKE: float = 0.6
## O que o protagonista sente no resgate que faz, e o que o Caio diz do outro.
const RESCUE_LINES: Dictionary = {
	Rescue.ABEL: "(Você ergue a viga na força. Algo estala nas costas.)",
	Rescue.LIA: "(Você arromba a porta no ombro. O vidro do visor corta a sua mão.)",
}
const CAIO_LINES: Dictionary = {
	Rescue.ABEL: "Abri a porta! Ela tá respirando!",
	Rescue.LIA: "Tirei ele da viga! A perna tá feia.",
}
## Onde o grupo se junta depois do resgate, no corredor, antes da primeira queda: o
## protagonista, o Caio e a Lia, em metros.
const REGROUP_SPOTS: Array[Vector2] = [
	Vector2(12.4, 12.0), Vector2(12.4, 13.0), Vector2(11.4, 12.6)
]
## Onde o Renan e a menina viram infectados (no fundo da sala, atrás do grupo), e onde a
## escada principal fica tomada.
const RENAN_AT := Vector2(3.0, 7.5)
const GIRL_AT := Vector2(4.0, 8.0)
const STAIRS_CROWD: Array[Vector2] = [Vector2(1.2, 11.2), Vector2(1.0, 13.0)]
const DOOR_SPOT := Vector2(28.8, 12.2)
## A partir de quantos metros o professor é trazido para junto da porta.
const ABEL_CATCH_UP_M: float = 3.0
## Quanto tempo a dica de esquivar fica sozinha na tela antes da primeira sombra.
const DODGE_HINT_LEAD: float = 0.5
## O intervalo entre as quedas da sequência do corredor, em segundos.
const DEBRIS_GAP: float = 0.7
const LOOK_BACK_TEXT: String = (
	"O professor, de olhos fechados, com as costas contra a porta." + " Ela pula a cada batida."
)

var _rescue: Rescue = Rescue.NONE
var _busy: bool = false


func _setup() -> void:
	(piece("PortaDoLab") as Interactable).interacted.connect(_on_lab_door)
	(piece("EscadaPrincipal") as Interactable).interacted.connect(_on_main_stairs)
	(piece("OlharParaTras") as Interactable).interacted.connect(_on_look_back)
	(piece("Desabamento1") as TriggerZone).entered.connect(_on_collapse_1)
	(piece("Desabamento2") as TriggerZone).entered.connect(_on_collapse_2)
	(piece("EscadaTomada") as TriggerZone).entered.connect(_on_stairs_taken)
	(piece("PortaCortaFogoZona") as TriggerZone).entered.connect(_on_fire_door)


func _start() -> void:
	var state := Story.state
	if state.has_flag(DECISION_MILESTONE):
		_after_rescue(false)
		_release_the_infected()
		_after_decision()
	elif state.has_flag(RESCUE_MILESTONE):
		_after_rescue(false)
		_release_the_infected()
	if state.has_flag(ARRIVED_MILESTONE):
		# Um save do meio da cena, antes do resgate: a pergunta do Caio volta.
		if not state.has_flag(RESCUE_MILESTONE):
			_ask_who()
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


## O resgate que a resposta da conversa pediu, ou NONE se ela não respondeu.
static func chosen_rescue(state: StoryState) -> Rescue:
	if state.has_flag(CHOSE_ABEL_FLAG):
		return Rescue.ABEL
	if state.has_flag(CHOSE_LIA_FLAG):
		return Rescue.LIA
	return Rescue.NONE


## O ferimento de quem faz o resgate `target`: a viga distende as costas; a porta, corta.
static func injury_for(target: Rescue) -> Injury.Kind:
	return Injury.Kind.STRAINED_BACK if target == Rescue.ABEL else Injury.Kind.CUT


# O clarão, o escuro, o letreiro e um respiro: o Caio ajuda a levantar. Depois, a explosão
# e os dois pedidos de socorro, cada um de um lugar.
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
		caio.guide_to(player.position_m() + Vector2(0.9, 0.0))
	await cutscene.wait(2.4)
	SpeechBubble.say_on(player, "(O Caio puxa você pelo braço. As pernas obedecem.)", 2.6)
	await cutscene.wait(2.8)
	camera.shake(EXPLOSION_SHAKE)
	noise.emit_noise(Vector2(7.0, 12.0), 30.0)
	Notices.post("A cantina explodiu no térreo. O prédio está desabando.")
	await cutscene.wait(1.4)
	(piece("Abel") as Npc).say("Me ajuda aqui. A viga... acho que quebrou.")
	await cutscene.wait(2.4)
	SpeechBubble.say_on(
		piece("PortaDoLab") as Node2D, "Socorro! A porta não abre! Tem fumaça aqui!"
	)
	await cutscene.wait(2.4)
	await _ask_who()


# O Caio pergunta quem cada um tira: uma escolha explícita, com os nomes, sem relógio. Se
# a conversa não abrir, a escolha fica nas próprias peças (a viga e a porta).
func _ask_who() -> void:
	if _busy or _rescue != Rescue.NONE:
		return
	cutscene.set_control(false)
	await talk(CHOICE_DIALOGUE)
	var target := chosen_rescue(Story.state)
	if target != Rescue.NONE:
		await _do_rescue(target)
		return
	cutscene.set_control(true)
	Story.set_objective(Objective.new(HELP, "O professor e a Lia pedem ajuda. Ajude um deles."))


func _on_npc_talked(npc: Npc) -> void:
	if npc.npc_id == &"abel" and _rescue == Rescue.NONE:
		_do_rescue(Rescue.ABEL)
	else:
		super(npc)


func _on_lab_door(_by: Player) -> void:
	if _rescue == Rescue.NONE:
		_do_rescue(Rescue.LIA)


# O protagonista faz um resgate e se machuca nele; o Caio faz o outro. O grupo se junta no
# corredor, e o resultado aparece na tela: quem se machucou, e como.
func _do_rescue(target: Rescue) -> void:
	if _busy or _rescue != Rescue.NONE or target == Rescue.NONE:
		return
	_busy = true
	cutscene.set_control(false)
	await cutscene.fade_out(0.5)
	_rescue = target
	if target == Rescue.ABEL:
		Story.state.set_flag(RESCUED_ABEL_FLAG)
	else:
		Story.state.set_flag(RESCUED_LIA_FLAG)
		Story.state.add_trust(LIA, LIA_DOOR_TRUST)
	_after_rescue(true)
	await cutscene.fade_in(0.5)
	SpeechBubble.say_on(player, RESCUE_LINES[target] as String, 3.2)
	var kind := injury_for(target)
	if player.survivor.injuries.add(kind):
		Notices.post(Injury.notice(Player.SURVIVOR_NAME, kind))
	await cutscene.wait(2.6)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, CAIO_LINES[target] as String, 2.6)
	await cutscene.wait(2.4)
	await _first_infected()
	Story.reach_milestone(RESCUE_MILESTONE)
	_busy = false


# O grupo junto: a Lia entra no grupo e o professor vai apoiado em quem o tirou. Liga as
# quedas do corredor e fecha a escada principal. `fresh` é o resgate acabado de fazer: o
# grupo é posto junto no corredor.
func _after_rescue(fresh: bool) -> void:
	_rescue = Rescue.ABEL if Story.state.has_flag(RESCUED_ABEL_FLAG) else Rescue.LIA
	var lia := join_party(LIA)
	var caio := party.member(CAIO)
	# A maçaneta quente do laboratório queimou as mãos dela: uma ferida de verdade, que a
	# pomada da farmácia trata.
	if lia != null and LiaBurn.apply(lia.survivor, Story.state):
		Notices.post(Injury.notice(lia.survivor.display_name, Injury.Kind.BURN))
	if fresh:
		_place(player, REGROUP_SPOTS[0])
		_place(caio, REGROUP_SPOTS[1])
		_place(lia, REGROUP_SPOTS[2])
		for companion: Companion in [caio, lia]:
			if companion != null:
				companion.stop_guiding()
	var abel := piece("Abel") as Npc
	abel.set_talkable(false)
	var helper: Node2D = player if _rescue == Rescue.ABEL or caio == null else caio
	if fresh:
		abel.global_position = helper.global_position + Vector2(-0.9, -0.4) * GameConfig.PX_PER_M
	abel.follow(helper, 0.9)
	(piece("Viga") as Node2D).position.y -= 0.6 * GameConfig.PX_PER_M
	for zone: String in ["Desabamento1", "Desabamento2", "EscadaTomada", "PortaCortaFogoZona"]:
		(piece(zone) as TriggerZone).armed = true
	Story.set_objective(
		Objective.new(FLEE, "Fuja pela escada de incêndio, no fim do corredor.").at(DOOR_SPOT)
	)


func _place(body: Node2D, spot_m: Vector2) -> void:
	if body == null:
		return
	body.global_position = spot_m * GameConfig.PX_PER_M
	body.reset_physics_interpolation()


# Sem controle: o Renan, de pé no fundo da sala, vira o primeiro infectado e morde a menina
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
	_release_the_infected()
	cutscene.set_control(true)


# A escada principal fica tomada: os infectados vêm por trás do grupo.
func _release_the_infected() -> void:
	for spot: Vector2 in STAIRS_CROWD:
		enemies.spawn(common_infected, spot)


# A primeira queda: a dica com o botão, logo antes; a sombra cresce devagar.
func _on_collapse_1(_by: Player) -> void:
	Notices.post(InputPrompts.hint(InputScheme.DODGE, "esquivar", InputDevice.is_gamepad()))
	await cutscene.wait(DODGE_HINT_LEAD)
	(piece("Teto1") as FallingDebris).drop()


# Depois, três em sequência.
func _on_collapse_2(_by: Player) -> void:
	for debris_name: String in ["Teto2", "Teto3", "Teto4"]:
		(piece(debris_name) as FallingDebris).drop()
		await cutscene.wait(DEBRIS_GAP)


func _on_stairs_taken(_by: Player) -> void:
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Escada de incêndio! No fim do corredor!")


# A escada principal: antes do resgate, ele não deixa ninguém para trás; depois, está
# tomada.
func _on_main_stairs(by: Player) -> void:
	if _rescue == Rescue.NONE:
		SpeechBubble.say_on(by, "Não vou deixar eles pra trás.")
	else:
		SpeechBubble.say_on(by, "Tomada. Por aqui não dá.")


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


# O professor fica sentado ao lado da escada de incêndio. A saída tem prioridade 1 na cena,
# para ele não tomar o botão de quem chega na porta.
func _after_decision() -> void:
	var abel := piece("Abel") as Npc
	abel.stop_following()
	abel.global_position = (DOOR_SPOT + Vector2(0.6, 0.0)) * GameConfig.PX_PER_M
	abel.dialogue = ""
	abel.comment = "Faz a conta."
	abel.speaks_comment = true
	abel.prompt = "Falar"
	abel.set_talkable(true)
	(piece("EscadaDeIncendio") as Exit).locked = false
	(piece("OlharParaTras") as Interactable).enabled = true
	Story.set_objective(Objective.new(LEAVE, "Desça pela escada de incêndio.").at(DOOR_SPOT))


func _on_look_back(by: Player) -> void:
	Story.state.set_flag(LOOKED_BACK_FLAG)
	SpeechBubble.say_on(by, LOOK_BACK_TEXT, 5.0)
