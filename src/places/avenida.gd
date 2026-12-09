extends GameLevel
## Cena 6: a Antônio Carlos, no fim da manhã. Ensina a tratar um ferimento pela mochila
## (5b), a corrida sem stamina (MV04) e o combate com o pé de cabra.
##
## 5b, atrás do muro do campus: o ferimento do resgate dói. A Lia diz "Deixa eu ver isso",
## põe na mochila o remédio certo se faltar, e o objetivo pede para abrir a mochila e usar
## o item em si mesmo; só então o caminho segue. Sem ferimento, nada disso acontece.
##
## Parte 1, a rua residencial: uma janela se quebra e um infectado de perna torta cai lá de
## cima; basta correr até o fim da rua. Parte 2, a avenida: o homem de terno que vira diante
## do grupo, a Lia que tosse, a escolha do ônibus (o alarme de um carro tira os infectados
## de perto dele) e a mulher de avental, que precisa de dois golpes. Depois da luta, o Caio
## leva o grupo para as ruas de trás. Num save antigo em que o Caio ficou com o pé de cabra
## no resgate, ele o devolve numa esquina.

const TITLE: String = "Dia 0, fim da manhã"
const SUBTITLE: String = "Uns quarenta minutos a pé até em casa."
const GO_HOME: StringName = &"chegar_em_casa"
const RUN: StringName = &"correr_ate_a_avenida"
const ALARM_GOAL: StringName = &"disparar_o_alarme"
const DEFEND: StringName = &"defender_a_lia"
const FOLLOW_CAIO: StringName = &"seguir_o_caio"
const ARRIVED_MILESTONE: StringName = &"marco_chegou_a_avenida"
const BUS_MILESTONE: StringName = &"marco_onibus"
const APRON_MILESTONE: StringName = &"marco_mulher_de_avental"
const RETURNED_CROWBAR_FLAG: StringName = &"pe_de_cabra_devolvido"
## O curativo de atrás do muro já aconteceu (ou não havia ferimento).
const WOUND_CARED_FLAG: StringName = &"tratou_o_ferimento"
const TREAT: StringName = &"tratar_o_ferimento"
## Quanto tempo a Lia espera o protagonista se tratar antes de fazer ela mesma, em segundos
## de jogo (com a mochila aberta, o jogo pausa e o tempo não corre).
const WOUND_CARE_TIMEOUT: float = 45.0
const WOUND_CARE_POLL: float = 0.25
const PAIN_LINES: Dictionary = {
	Injury.Kind.STRAINED_BACK: "(As costas fisgam. Ele para, com a mão no muro.)",
	Injury.Kind.CUT: "(A mão lateja. O sangue escorre pelo punho.)",
}
const HELP_BUS_FLAG: StringName = &"ajudar_onibus"
const HELPED_BUS_FLAG: StringName = &"ajudou_onibus"
const SKIPPED_BUS_FLAG: StringName = &"seguiu_onibus"
## Um dos passageiros pode reaparecer mais tarde (RF13).
const PASSENGER_FLAG: StringName = &"passageiro_do_onibus_vivo"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const LAME_PATH: String = "res://data/enemies/infectado_manco.tres"
const APRON_PATH: String = "res://data/enemies/mulher_de_avental.tres"
const INFECTED_SKIN := Color("6f8597")
const WINDOW_SPOT := Vector2(18.0, 6.0)
const STREET_END := Vector2(40.0, 11.0)
## Mais longe que isto do protagonista, o de perna torta fica para trás na multidão.
const LEFT_BEHIND_M: float = 5.0
const SUIT_STOP := Vector2(56.0, 6.2)
const SUIT_GONE := Vector2(61.0, 0.6)
const BUS_CENTER := Vector2(78.0, 11.0)
## Quantos metros depois do ônibus o Caio lembra dele, se a escolha foi ajudar.
const BUS_WARN_PAST_M: float = 6.0
const BUS_CROWD: Array[Vector2] = [
	Vector2(81.0, 7.2),
	Vector2(81.4, 9.0),
	Vector2(80.8, 10.6),
	Vector2(81.6, 12.0),
	Vector2(81.0, 13.4),
	Vector2(81.5, 14.8),
	Vector2(82.6, 11.2),
]
## Sem infectado vivo até esta distância do ônibus, os passageiros conseguem fugir.
const BUS_FREE_RADIUS_M: float = 8.0
const PASSENGER_EXIT := Vector2(126.0, 11.0)
const APRON_SPOT := Vector2(97.6, 13.4)
const BACK_STREETS := Vector2(111.0, 19.0)
const OTHER_WAY_LINE: String = (
	"Pela avenida a gente não chega. Conheço um caminho pelas ruas de trás, beirando o"
	+ " córrego."
)

var _lame: Infected
var _apron: Infected
var _bus_crowd: InfectedGroup = InfectedGroup.new()
var _bus_check: Timer
var _guide_call: GuideCall
var _bus_asked: bool = false
var _bus_warned: bool = false


func _setup() -> void:
	(piece("Janela") as TriggerZone).entered.connect(_on_window)
	(piece("FimDaRua") as TriggerZone).entered.connect(_on_street_end)
	(piece("Esquina") as TriggerZone).entered.connect(_on_corner)
	(piece("PertoDoOnibus") as TriggerZone).entered.connect(_on_near_bus)
	(piece("Avental") as TriggerZone).entered.connect(_on_apron_zone)
	var alarm := _alarm()
	alarm.interactable.enabled = false
	alarm.activated.connect(_on_alarm)
	alarm.finished.connect(_on_alarm_over)
	enemies.enemy_died.connect(_on_infected_died)
	_bus_check = Timer.new()
	_bus_check.wait_time = 0.5
	_bus_check.timeout.connect(_check_bus)
	add_child(_bus_check)
	(piece("HomemDeTerno") as Npc).visible = false


func _start() -> void:
	var state := Story.state
	if not state.has_flag(HELPED_BUS_FLAG):
		for spot: Vector2 in BUS_CROWD:
			_bus_crowd.add(enemies.spawn(common_infected, spot))
	else:
		_clear_passengers()
	if state.has_flag(HELP_BUS_FLAG) and not state.has_flag(BUS_MILESTONE):
		_arm_alarm()
	if state.has_flag(APRON_MILESTONE):
		# Depois da luta, a cena volta só com o caminho das ruas de trás.
		for zone: String in ["Janela", "FimDaRua", "Esquina", "PertoDoOnibus", "Avental"]:
			(piece(zone) as TriggerZone).armed = false
		_bus_check.stop()
		_follow_caio()
		return
	if not state.has_flag(ARRIVED_MILESTONE):
		Story.set_objective(_home_objective())
		Story.reach_milestone(ARRIVED_MILESTONE)
		await _play_opening()
		await _care_for_wound()


## Diz se o protagonista está com o pé de cabra (pegou no estacionamento). Num save antigo,
## em que o Caio ficou com ele no resgate, ele só volta na esquina.
func has_crowbar() -> bool:
	return Crowbar.is_held(place_id, Story.state)


## Os infectados que batem no ônibus.
func bus_crowd() -> InfectedGroup:
	return _bus_crowd


## A mulher de avental, enquanto a luta dura.
func apron() -> Infected:
	return _apron


func guide_call() -> GuideCall:
	return _guide_call


# 5b: o ferimento do resgate dói. A Lia olha, põe o remédio na mochila se faltar e espera o
# protagonista se tratar pela mochila. Sem ferimento, segue direto. Se o tempo passar, a
# Lia trata ela mesma: a cena nunca trava.
func _care_for_wound() -> void:
	var state := Story.state
	var kind := WoundCare.injury_to_treat(player.survivor)
	if kind < 0 or state.has_flag(WOUND_CARED_FLAG):
		state.set_flag(WOUND_CARED_FLAG)
		return
	cutscene.set_control(false)
	SpeechBubble.say_on(player, PAIN_LINES.get(kind, "(Dói.)") as String, 2.6)
	await cutscene.wait(2.2)
	var lia := party.member(LIA)
	var lia_sheet: Survivor = lia.survivor if lia != null else null
	if lia != null:
		SpeechBubble.say_on(lia, "Deixa eu ver isso.", 2.4)
		await cutscene.wait(2.0)
	var missing := WoundCare.missing_supplies(kind, party.survivors())
	if not missing.is_empty() and WoundCare.hand_over(missing, player.survivor, lia_sheet) > 0:
		if lia != null:
			SpeechBubble.say_on(lia, "Toma. Peguei no laboratório. Põe tu mesmo.", 2.8)
		Notices.post("A Lia pôs na mochila o que trata %s." % _injury_name(kind))
	var gamepad := InputDevice.is_gamepad()
	Story.set_objective(
		Objective.new(
			TREAT,
			(
				"Trate o ferimento: abra a mochila [%s]"
				% InputPrompts.label(InputScheme.CHARACTER, gamepad)
			)
		)
	)
	Notices.post(InputPrompts.hint(InputScheme.CHARACTER, "mochila: usar o item em você", gamepad))
	var waited := 0.0
	while player.survivor.injuries.has(kind) and waited < WOUND_CARE_TIMEOUT:
		await cutscene.wait(WOUND_CARE_POLL)
		waited += WOUND_CARE_POLL
	if player.survivor.injuries.has(kind):
		_treat_for_him(kind)
		if lia != null:
			SpeechBubble.say_on(lia, "Fica quieto. Eu faço.", 2.4)
	elif lia != null:
		SpeechBubble.say_on(lia, "Isso. Agora aguenta firme.", 2.4)
	state.set_flag(WOUND_CARED_FLAG)
	Story.set_objective(_home_objective())
	cutscene.set_control(true)


# O tempo passou: a Lia trata com o que houver nas mochilas; sem nada, o ferimento fica (a
# farmácia, mais à frente, tem o resto).
func _treat_for_him(kind: Injury.Kind) -> void:
	var group := party.survivors()
	for alternative: PackedStringArray in Injury.treatments(kind):
		var item := ItemCatalog.find(StringName(alternative[0]))
		for sheet: Survivor in group:
			if item != null and sheet.backpack.count_of(item.id) > 0:
				var used := ItemUse.apply(item, sheet.backpack, player.survivor, group)
				if used.effect == ItemUse.Effect.TREAT:
					Notices.post(ItemUse.summary(used, player.survivor))
					return


func _injury_name(kind: Injury.Kind) -> String:
	return Injury.display_name(kind).to_lower()


func _companion_dialogue(companion_id: StringName) -> String:
	if companion_id == LIA:
		return "lia_tosse"
	if (
		companion_id == CAIO
		and Story.state.has_flag(SKIPPED_BUS_FLAG)
		and not Story.state.has_flag(APRON_MILESTONE)
	):
		return "caio_calado"
	return ""


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE, SUBTITLE)
	await cutscene.wait(2.8)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	cutscene.set_control(true)


func _alarm() -> NoiseSource:
	return piece("CarroComAlarme") as NoiseSource


# Parte 1: a janela do segundo andar se quebra e o de perna torta vem.
func _on_window(_by: Player) -> void:
	camera.shake(DEBRIS_SHAKE)
	noise.emit_noise(WINDOW_SPOT, 22.0)
	_lame = enemies.spawn(_load_infected(LAME_PATH), WINDOW_SPOT)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Corre! CORRE!")
	Notices.post("Correr não cansa. Corra até o fim da rua.")
	Story.set_objective(Objective.new(RUN, "Corra até o fim da rua.").at(STREET_END))


func _on_street_end(_by: Player) -> void:
	if _is_alive(_lame) and _lame.position_m().distance_to(player.position_m()) > LEFT_BEHIND_M:
		enemies.release(_lame)
		Notices.post("O de perna torta ficou para trás, no meio da gente correndo.")
	_lame = null
	Story.set_objective(_home_objective())
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "(Tosse.)")
	_play_suit()


# O homem de terno corre do lado do grupo, tropeça, tosse, para e vira.
func _play_suit() -> void:
	var suit := piece("HomemDeTerno") as Npc
	if suit == null:
		return
	suit.visible = true
	suit.say("Sai da frente! Sai!")
	await suit.walk_to(SUIT_STOP, 4.6)
	if not is_instance_valid(suit):
		return
	suit.say("(Tropeça. Tosse. Para.)")
	await cutscene.wait(1.6)
	suit.color = INFECTED_SKIN
	suit.say("(A pele fica cinza. Os olhos, leitosos.)")
	await cutscene.wait(1.4)
	await suit.walk_to(SUIT_GONE, 5.5)
	remove_piece(suit)


# Numa esquina, o Caio devolve o pé de cabra (num save antigo em que ficou com ele no
# resgate; hoje o protagonista sempre sai do estacionamento com ele).
func _on_corner(_by: Player) -> void:
	_return_crowbar()


func _return_crowbar() -> void:
	if has_crowbar():
		return
	Story.state.set_flag(RETURNED_CROWBAR_FLAG)
	arm()
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Isso aqui é teu.")
	Notices.post("Pé de cabra de volta.")


func _empty_hands_line() -> String:
	return "De mão vazia, não. O pé de cabra tá com o Caio."


# O ônibus atravessado: a escolha de ajudar ou seguir.
func _on_near_bus(_by: Player) -> void:
	var state := Story.state
	if _bus_asked or state.has_flag(HELP_BUS_FLAG) or state.has_flag(SKIPPED_BUS_FLAG):
		return
	_bus_asked = true
	cutscene.set_control(false)
	for index: int in 3:
		var passenger := piece("Passageiro%d" % (index + 1)) as Npc
		if passenger != null:
			passenger.say("(Bate no vidro.)")
	await cutscene.wait(1.0)
	await talk("onibus")
	cutscene.set_control(true)
	if state.has_flag(HELP_BUS_FLAG):
		_arm_alarm()
	else:
		Story.reach_milestone(BUS_MILESTONE)


func _arm_alarm() -> void:
	var alarm := _alarm()
	alarm.interactable.enabled = true
	var target := alarm.global_position / GameConfig.PX_PER_M
	Story.set_objective(
		Objective.new(ALARM_GOAL, "Dispare o alarme do carro e se esconda.").at(target)
	)
	_bus_check.start()


func _on_alarm() -> void:
	_alarm().interactable.enabled = false
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Agora! Pra trás dos carros!")
	if not Story.state.has_flag(BUS_MILESTONE):
		var bus := piece("OnibusPorDentro") as Node2D
		var hide := Objective.new(ALARM_GOAL, "Fique atrás dos carros até eles largarem o ônibus.")
		Story.set_objective(hide.at(bus.global_position / GameConfig.PX_PER_M) if bus else hide)


# O alarme acabou e ainda há infectados no ônibus: o que falta é tirá-los de lá.
func _on_alarm_over() -> void:
	if Story.state.has_flag(BUS_MILESTONE) or not Story.state.has_flag(HELP_BUS_FLAG):
		return
	Story.set_objective(
		Objective.new(ALARM_GOAL, "Tire os que sobraram de perto do ônibus.").at(BUS_CENTER)
	)


# O caminho para casa, com a seta: o ônibus atravessado e, depois dele, o fim da avenida.
func _home_objective() -> Objective:
	var next := "Avental" if Story.state.has_flag(BUS_MILESTONE) else "PertoDoOnibus"
	var spot := piece(next) as Node2D
	var objective := Objective.new(GO_HOME, "Siga pela avenida, rumo a casa.")
	return objective.at(spot.global_position / GameConfig.PX_PER_M) if spot else objective


# Sem infectado perto do ônibus (atraídos pelo alarme ou mortos), os passageiros fogem.
func _check_bus() -> void:
	if _bus_crowd.count_near(BUS_CENTER, BUS_FREE_RADIUS_M) > 0:
		_warn_leaving_the_bus()
		return
	_bus_check.stop()
	var state := Story.state
	state.set_flag(HELPED_BUS_FLAG)
	state.set_flag(PASSENGER_FLAG)
	state.add_trust(CAIO, 1)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Valeu, cara.")
	Story.set_objective(_home_objective())
	Story.reach_milestone(BUS_MILESTONE)
	for index: int in 3:
		var passenger := piece("Passageiro%d" % (index + 1)) as Npc
		if passenger != null:
			_flee(passenger, index)


# Quem escolheu ajudar e segue em frente ouve o Caio antes de a escolha virar "seguir".
func _warn_leaving_the_bus() -> void:
	if _bus_warned or player.position_m().x < BUS_CENTER.x + BUS_WARN_PAST_M:
		return
	_bus_warned = true
	var caio := party.member(CAIO)
	SpeechBubble.say_on(caio if caio != null else player, "E o ônibus, cara? Tem gente lá dentro.")


func _flee(passenger: Npc, index: int) -> void:
	if index == 0:
		passenger.say("Obrigado! Obrigado!")
	await passenger.walk_to(PASSENGER_EXIT + Vector2(0.0, index * 1.2 - 1.2), 4.5)
	remove_piece(passenger)


func _clear_passengers() -> void:
	for index: int in 3:
		remove_piece(piece("Passageiro%d" % (index + 1)))


# A mulher de avental sai de trás de um carro bem na frente da Lia.
func _on_apron_zone(_by: Player) -> void:
	var state := Story.state
	if state.has_flag(APRON_MILESTONE) or _is_alive(_apron):
		return
	if not state.has_flag(BUS_MILESTONE):
		# Passou pelo ônibus sem ter disparado o alarme: conta como seguir.
		_bus_check.stop()
		_alarm().interactable.enabled = false
		state.set_flag(SKIPPED_BUS_FLAG)
		state.add_trust(CAIO, -1)
		Story.reach_milestone(BUS_MILESTONE)
	_return_crowbar()
	_set_companions_fighting(false)
	_apron = enemies.spawn(_load_infected(APRON_PATH), APRON_SPOT)
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "Ai! AI!")
	var gamepad := InputDevice.is_gamepad()
	(
		Notices
		. post(
			(
				"%s · %s no meio da luta"
				% [
					InputPrompts.hint(InputScheme.ATTACK, "atacar", gamepad),
					InputPrompts.hint(InputScheme.DODGE, "esquivar", gamepad),
				]
			)
		)
	)
	Story.set_objective(Objective.new(DEFEND, "Defenda a Lia."))


func _on_infected_died(infected: Infected) -> void:
	if infected == _apron and _apron != null:
		_apron = null
		_after_apron()


# Depois da luta: o braço formiga, o protagonista vomita, e o Caio conhece outro caminho.
func _after_apron() -> void:
	_set_companions_fighting(true)
	cutscene.set_control(false)
	await cutscene.wait(0.8)
	SpeechBubble.say_on(player, "(Olha para o pé de cabra. O braço formiga.)", 2.4)
	await cutscene.wait(2.4)
	SpeechBubble.say_on(player, "(Vomita na calçada.)", 2.4)
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, "(Segura o ombro até terminar.)", 2.6)
	await cutscene.wait(2.6)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, OTHER_WAY_LINE, 4.0)
	await cutscene.wait(2.0)
	cutscene.set_control(true)
	Story.reach_milestone(APRON_MILESTONE)
	_follow_caio()


func _follow_caio() -> void:
	Story.set_objective(
		Objective.new(FOLLOW_CAIO, "Siga o Caio pelas ruas de trás.").at(BACK_STREETS)
	)
	var caio := party.member(CAIO)
	if caio == null or _guide_call != null:
		return
	caio.guide_to(BACK_STREETS + Vector2(-1.2, -0.6))
	_guide_call = GuideCall.new(caio, player, "É por aqui. As ruas de trás!")
	add_child(_guide_call)


func _set_companions_fighting(value: bool) -> void:
	for member: Companion in party.members():
		member.fights = value


func _is_alive(infected: Infected) -> bool:
	return is_instance_valid(infected) and infected.active and not infected.brain.is_dead()
