extends GameLevel
## Cena 7, parte 1: pelas ruas de trás, beirando o córrego, à tarde. Ensina a furtividade.
##
## No começo da rua, uma buzina toca longe, e um bando inteiro vira a cabeça e corre para
## lá: a regra do barulho aparece sem texto. O Caio vai na frente e ensina na prática
## (correr faz barulho, andar faz pouco, agachado quase nada; colar no muro e parar na
## esquina). Adiante, um homem preso num carro capotado pede socorro, com três infectados em
## volta: lutar ou atraí-los com o alarme de um carro tira o homem de lá, e ele dá uma
## lanterna; seguir deixa o homem para trás.

const TITLE: String = "Dia 0, tarde"
const GO_HOME_QUIETLY: StringName = &"chegar_em_casa_sem_barulho"
const ARRIVED_MILESTONE: StringName = &"marco_ruas_de_tras"
const MAN_MILESTONE: StringName = &"marco_homem_do_carro"
const HELPED_MAN_FLAG: StringName = &"ajudou_homem_do_carro"
const LEFT_MAN_FLAG: StringName = &"deixou_homem_do_carro"
const CAIO: StringName = &"caio"
const FLASHLIGHT: StringName = &"lanterna"
const PACK_CENTER := Vector2(19.0, 11.5)
const PACK_SIZE: int = 5
const PACK_SPREAD: float = 1.8
const CAR_CENTER := Vector2(44.0, 12.4)
const CAR_CROWD: Array[Vector2] = [Vector2(41.4, 11.0), Vector2(46.8, 11.4), Vector2(44.2, 14.4)]
## Sem infectado vivo até esta distância do carro, o homem consegue sair.
const CAR_FREE_RADIUS_M: float = 7.0
const MAN_EXIT := Vector2(44.0, -2.0)
const HOME_CORNER := Vector2(66.0, 12.4)
const HORN_DELAY: float = 1.2
const CALL_INTERVAL: float = 4.0
const HELP_LINE: String = "Socorro! Alguém me tira daqui!"
const RUN_TIP: String = "Correndo, eles escutam. Andando, menos. Agachado, quase nada."
const WALL_TIP: String = "Cola no muro. E para na esquina antes de virar."

var _car_crowd: InfectedGroup = InfectedGroup.new()
var _man_timer: Timer
var _guide_call: GuideCall


func _setup() -> void:
	(piece("Dica1") as TriggerZone).entered.connect(_on_run_tip)
	(piece("Dica2") as TriggerZone).entered.connect(_on_wall_tip)
	(piece("PertoDoCarro") as TriggerZone).entered.connect(_on_near_car)
	(piece("Esquina") as TriggerZone).entered.connect(_on_corner)
	(piece("Buzina") as NoiseSource).interactable.enabled = false
	_man_timer = Timer.new()
	_man_timer.wait_time = CALL_INTERVAL
	_man_timer.timeout.connect(_on_man_tick)
	add_child(_man_timer)


func _start() -> void:
	enemies.spawn_horde(common_infected, PACK_CENTER, PACK_SIZE, PACK_SPREAD)
	if not man_decided():
		for spot: Vector2 in CAR_CROWD:
			_car_crowd.add(enemies.spawn(common_infected, spot))
		_man_timer.start()
	else:
		remove_piece(piece("HomemDoCarro"))
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.set_objective(Objective.new(GO_HOME_QUIETLY, "Chegue em casa sem chamar atenção."))
		Story.reach_milestone(ARRIVED_MILESTONE)
		await _play_opening()
	# A buzina toca a cada chegada: é ela que tira o bando do caminho. O Caio só sai na
	# frente depois dela.
	await cutscene.wait(HORN_DELAY)
	await _horn()
	_guide()


## Diz se o destino do homem do carro já foi decidido (ajudado ou deixado).
func man_decided() -> bool:
	return Story.state.has_flag(HELPED_MAN_FLAG) or Story.state.has_flag(LEFT_MAN_FLAG)


## Os três infectados em volta do carro capotado.
func car_crowd() -> InfectedGroup:
	return _car_crowd


func guide_call() -> GuideCall:
	return _guide_call


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE)
	await cutscene.wait(1.8)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	cutscene.set_control(true)


# Uma buzina toca longe, na rua lateral: o bando vira e corre para lá.
func _horn() -> void:
	(piece("Buzina") as NoiseSource).activate()
	await cutscene.wait(2.6)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Viu? Buzina, alarme... eles correm pro barulho.", 3.5)


# O Caio vai na frente, pela margem do córrego, até a esquina de casa.
func _guide() -> void:
	var caio := party.member(CAIO)
	if caio == null or _guide_call != null:
		return
	caio.guide_to(HOME_CORNER)
	_guide_call = GuideCall.new(caio, player, "Por aqui. Devagar.")
	add_child(_guide_call)


func _on_run_tip(_by: Player) -> void:
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, RUN_TIP, 4.0)
	var gamepad := InputDevice.is_gamepad()
	(
		Notices
		. post(
			(
				"%s · %s"
				% [
					InputPrompts.hint(InputScheme.CROUCH, "agachar", gamepad),
					InputPrompts.hint(InputScheme.WALK, "andar", gamepad),
				]
			)
		)
	)


func _on_wall_tip(_by: Player) -> void:
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, WALL_TIP, 4.0)


func _on_near_car(_by: Player) -> void:
	if man_decided():
		return
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Tem alguém preso ali dentro.")
	Notices.post("Lute, ou use o alarme do carro para atrair os três para longe.")


# O homem chama de tempos em tempos; com o carro livre, ele sai.
func _on_man_tick() -> void:
	if man_decided():
		_man_timer.stop()
		return
	if _car_crowd.count_near(CAR_CENTER, CAR_FREE_RADIUS_M) == 0:
		_man_timer.stop()
		_free_man()
		return
	var man := piece("HomemDoCarro") as Npc
	if man != null:
		man.say(HELP_LINE)


func _free_man() -> void:
	var state := Story.state
	state.set_flag(HELPED_MAN_FLAG)
	Story.reach_milestone(MAN_MILESTONE)
	var man := piece("HomemDoCarro") as Npc
	if man == null:
		return
	man.say("Obrigado... obrigado. Toma, leva isso. Eu vou pro outro lado.")
	var item := ItemCatalog.find(FLASHLIGHT)
	if item == null:
		GameLog.error("lugar", "Item da lanterna ausente do catálogo.")
	else:
		if player.survivor.backpack.add(item) == 0:
			items.drop(item, 1, player.position_m())
		Notices.post("Recebeu: %s." % ItemCatalog.name_of(FLASHLIGHT))
	await cutscene.wait(2.5)
	if is_instance_valid(man):
		await man.walk_to(MAN_EXIT, 3.0)
		remove_piece(man)


# Virar a esquina com o homem ainda preso é deixá-lo para trás.
func _on_corner(_by: Player) -> void:
	if man_decided():
		return
	var state := Story.state
	state.set_flag(LEFT_MAN_FLAG)
	state.add_trust(CAIO, -1)
	_man_timer.stop()
	Story.reach_milestone(MAN_MILESTONE)
	SpeechBubble.say_on(player, "(Segura o braço do Caio.)")
	var caio := party.member(CAIO)
	if caio != null:
		await cutscene.wait(1.4)
		SpeechBubble.say_on(caio, "(Olha para você como se não te conhecesse.)", 3.0)
	# O homem para de pedir socorro antes de o grupo virar a esquina.
