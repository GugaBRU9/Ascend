extends GameLevel
## Cena 7, parte 1: pelas ruas de trás, beirando o córrego, à tarde. Ensina a furtividade.
##
## No começo da rua, uma buzina toca longe, e um bando pequeno vira a cabeça e corre para
## lá, e o Caio diz a regra numa conversa. Logo depois, o obstáculo: um bando grande
## parado no meio da rua, que não dá para enfrentar nem passar correndo. O Caio para e
## explica, numa conversa, como passar; depois, a dica de agachar e andar fica na tela até
## o jogador agachar. O caminho é a margem do córrego, atrás da fila de carros, onde
## andando ou agachado eles não escutam. Depois do caminhão, um canto seguro para treinar,
## e o teste: um homem preso num carro capotado pede socorro, com três infectados em volta;
## lutar ou atraí-los com o alarme de um carro tira o homem de lá, e ele dá uma lanterna;
## seguir deixa o homem para trás. Quando a casa vira o objetivo, a dica do mapa mostra
## onde ela está. Toda fala é uma conversa que para o jogo, uma vez só em cada momento.

const TITLE: String = "Dia 0, tarde"
const FREE_THE_MAN: StringName = &"tirar_o_homem_do_carro"
const GO_HOME_QUIETLY: StringName = &"chegar_em_casa_sem_barulho"
const PASS_THE_PACK: StringName = &"passar_pelo_bando"
const ARRIVED_MILESTONE: StringName = &"marco_ruas_de_tras"
const MAN_MILESTONE: StringName = &"marco_homem_do_carro"
const HELPED_MAN_FLAG: StringName = &"ajudou_homem_do_carro"
const LEFT_MAN_FLAG: StringName = &"deixou_homem_do_carro"
## Marca que o Caio já explicou a buzina: a buzina toca a cada chegada, a conversa só uma vez.
const HORN_EXPLAINED_FLAG: StringName = &"caio_explicou_a_buzina"
const CAIO: StringName = &"caio"
const FLASHLIGHT: StringName = &"lanterna"
## O bando pequeno que a buzina tira do caminho.
const PACK_CENTER := Vector2(19.0, 11.5)
const PACK_SIZE: int = 5
const PACK_SPREAD: float = 1.8
## O bando grande, parado na rua atrás da fila de carros: um infectado em cada ponto. Ficam
## a mais de 14 m da buzina (o alcance dela), para ela não os tirar dali.
const BIG_PACK: Array[Vector2] = [
	Vector2(35.5, 11.5),
	Vector2(37.0, 13.0),
	Vector2(38.5, 12.2),
	Vector2(41.0, 12.8),
	Vector2(42.5, 11.8),
	Vector2(43.5, 13.2),
	Vector2(45.0, 12.0),
	Vector2(46.5, 12.9),
]
## Onde o Caio para e espera, antes do bando, já na margem.
const PACK_STOP := Vector2(21.0, 17.4)
## O canto seguro depois do caminhão.
const SHELTER := Vector2(54.5, 17.0)
## Quanto tempo o Caio espera no canto seguro antes de seguir.
const SHELTER_WAIT: float = 5.0
const CAR_CENTER := Vector2(74.0, 12.4)
const CAR_CROWD: Array[Vector2] = [Vector2(71.4, 11.0), Vector2(76.8, 11.4), Vector2(74.2, 14.4)]
## Sem infectado vivo até esta distância do carro, o homem consegue sair.
const CAR_FREE_RADIUS_M: float = 7.0
const MAN_EXIT := Vector2(74.0, -2.0)
const HOME_CORNER := Vector2(92.0, 12.4)
const HORN_DELAY: float = 1.2
## De quanto em quanto tempo confere se o carro ficou livre, em segundos.
const CALL_INTERVAL: float = 4.0
## O nome do homem do carro na caixa de diálogo, antes de ele se apresentar.
const MAN_NAME: String = "Homem no carro"
const HORN_LINE: String = "Viu? Buzina, alarme... eles correm pro barulho."
const HELP_LINE: String = "Socorro! Alguém me tira daqui!"
const PACK_LINE: String = "Para. Olha lá. Não dá pra brigar com isso, nem passar correndo."
const RUN_TIP: String = "Correndo, eles escutam. Andando, menos. Agachado, quase nada."
const MARGIN_TIP: String = "Pela beira do córrego, atrás dos carros. Abaixa."
const WALL_TIP: String = "Aqui eles não veem. Cola no muro, e para na esquina antes de virar."
const SHELTER_NOTICE: String = "Canto seguro: treine agachar e andar antes de seguir."

var _car_crowd: InfectedGroup = InfectedGroup.new()
var _man_timer: Timer
# Perto do carro, com o homem ainda preso: o Caio espera a escolha em vez de guiar.
var _choosing: bool = false
var _guiding: bool = false
var _big_pack: InfectedGroup = InfectedGroup.new()
var _map_opened: bool = false
var _pack_seen: bool = false
var _crouched_once: bool = false
var _sheltered: bool = false


func _setup() -> void:
	(piece("Bando") as TriggerZone).entered.connect(_on_pack)
	(piece("Abrigo") as TriggerZone).entered.connect(_on_shelter)
	menus.character.tab_shown.connect(_on_tab_shown)
	(piece("PertoDoCarro") as TriggerZone).entered.connect(_on_near_car)
	(piece("Esquina") as TriggerZone).entered.connect(_on_corner)
	(piece("Buzina") as NoiseSource).interactable.enabled = false
	_man_timer = Timer.new()
	_man_timer.wait_time = CALL_INTERVAL
	_man_timer.timeout.connect(_on_man_tick)
	add_child(_man_timer)


func _start() -> void:
	enemies.spawn_horde(common_infected, PACK_CENTER, PACK_SIZE, PACK_SPREAD)
	for spot: Vector2 in BIG_PACK:
		_big_pack.add(enemies.spawn(common_infected, spot))
	if not man_decided():
		for spot: Vector2 in CAR_CROWD:
			_car_crowd.add(enemies.spawn(common_infected, spot))
		_man_timer.start()
	else:
		remove_piece(piece("HomemDoCarro"))
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		Story.set_objective(_home_objective())
		Story.reach_milestone(ARRIVED_MILESTONE)
		await _play_opening()
		_teach_map()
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


## Para onde o Caio guia agora: antes de agachar, ele para antes do bando; agachado, vai
## pela margem até o canto seguro; dali, até a esquina de casa.
func caio_goal() -> Vector2:
	if _sheltered:
		return HOME_CORNER
	return SHELTER if _crouched_once else PACK_STOP


## O bando grande parado na rua, o obstáculo da furtividade.
func big_pack() -> InfectedGroup:
	return _big_pack


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE)
	await cutscene.wait(1.8)
	cutscene.clear_title()
	await cutscene.fade_in(1.0)
	cutscene.set_control(true)


# Uma buzina toca longe, na rua lateral: o bando vira e corre para lá. Na primeira vez, o
# Caio explica, numa conversa.
func _horn() -> void:
	(piece("Buzina") as NoiseSource).activate()
	await cutscene.wait(2.6)
	if Story.state.has_flag(HORN_EXPLAINED_FLAG):
		return
	Story.state.set_flag(HORN_EXPLAINED_FLAG)
	await say([from(CAIO, HORN_LINE)])


# O Caio vai na frente, pela margem do córrego, até a esquina de casa. A seta do objetivo
# guia o jogador; o Caio não fica chamando.
func _guide() -> void:
	var caio := party.member(CAIO)
	if caio == null or _guiding:
		return
	_guiding = true
	caio.guide_to(caio_goal())
	if _choosing:
		caio.stop_guiding()


# O bando grande à vista: o Caio para e explica, numa conversa, como passar (o barulho de
# cada passo e o caminho pela margem). Depois, a dica de agachar e andar fica na tela até o
# jogador agachar. Agachado, o Caio vai na frente pela margem até o canto seguro.
func _on_pack(_by: Player) -> void:
	if _pack_seen or _sheltered:
		return
	_pack_seen = true
	var caio := party.member(CAIO)
	if caio != null:
		caio.guide_to(caio_goal())
	await say([from(CAIO, PACK_LINE), from(CAIO, RUN_TIP), from(CAIO, MARGIN_TIP)])
	if _sheltered:
		return
	var pass_it := Objective.new(PASS_THE_PACK, "Passe pelo bando sem ser ouvido.")
	Story.set_objective(pass_it.at(SHELTER))
	var gamepad := InputDevice.is_gamepad()
	teach(
		(
			"%s · %s"
			% [
				InputPrompts.hint(InputScheme.CROUCH, "agachar", gamepad),
				InputPrompts.hint(InputScheme.WALK, "andar", gamepad),
			]
		),
		_crouched
	)


# Conferido a cada quadro enquanto a dica de agachar está na tela.
func _crouched() -> bool:
	if not player.is_crouching():
		return false
	_after_crouch.call_deferred()
	return true


func _after_crouch() -> void:
	_crouched_once = true
	var caio := party.member(CAIO)
	if caio != null and not _sheltered:
		caio.guide_to(SHELTER)
	# A dica do mapa volta, se ela saiu antes de o jogador abrir o mapa.
	_teach_map()


# O canto seguro depois do caminhão: o bando ficou para trás, e o Caio explica, numa
# conversa, como seguir. Ele espera um pouco (dá para treinar ali) e segue para a esquina
# de casa.
func _on_shelter(_by: Player) -> void:
	if _sheltered:
		return
	_sheltered = true
	if not _choosing:
		Story.set_objective(_home_objective())
	var caio := party.member(CAIO)
	if caio != null:
		caio.guide_to(SHELTER)
	await say([from(CAIO, WALL_TIP)])
	Notices.post(SHELTER_NOTICE)
	await cutscene.wait(SHELTER_WAIT)
	if is_instance_valid(caio) and not _choosing:
		caio.guide_to(caio_goal())


# A casa vira o objetivo: a dica do mapa fica na tela até ele abrir o mapa (a casa está
# marcada nele).
func _teach_map() -> void:
	if _map_opened or is_teaching():
		return
	teach(InputPrompts.map_hint("a casa está marcada", InputDevice.is_gamepad()), _map_was_opened)


func _map_was_opened() -> bool:
	return _map_opened


func _on_tab_shown(tab: int) -> void:
	if tab == CharacterMenu.Tab.MAP:
		_map_opened = true


# Perto do carro capotado, o homem pede socorro e o Caio vê: uma conversa, uma vez só.
func _on_near_car(_by: Player) -> void:
	if man_decided() or _choosing:
		return
	_choosing = true
	var caio := party.member(CAIO)
	await say([line(MAN_NAME, HELP_LINE), from(CAIO, "Tem alguém preso ali dentro.")])
	if man_decided():
		return
	Notices.post("Lute, ou use o alarme do carro para atrair os três para longe.")
	# A escolha vira objetivo, e o Caio para de puxar para a esquina enquanto ela está em
	# aberto: virar a esquina é deixar o homem para trás.
	if is_instance_valid(caio):
		caio.stop_guiding()
	var car := piece("CarroComAlarme") as Node2D
	var choice := Objective.new(
		FREE_THE_MAN, "Tire o homem do carro (lute ou use o alarme), ou siga e deixe ele."
	)
	Story.set_objective(choice.at(car.global_position / GameConfig.PX_PER_M) if car else choice)


# Decidido o homem do carro: o objetivo volta a ser a casa, e o Caio volta a guiar.
func _resume_home() -> void:
	_choosing = false
	Story.set_objective(_home_objective())
	var caio := party.member(CAIO)
	if caio != null and _guiding:
		caio.guide_to(caio_goal())


func _home_objective() -> Objective:
	var street := piece("RuaDeCasa") as Node2D
	var home := Objective.new(GO_HOME_QUIETLY, "Chegue em casa sem chamar atenção.")
	return home.at(street.global_position / GameConfig.PX_PER_M) if street else home


# Com o carro livre, o homem sai. (O pedido de socorro é a conversa de perto do carro, uma
# vez só, e não um grito repetido.)
func _on_man_tick() -> void:
	if man_decided():
		_man_timer.stop()
		return
	if _car_crowd.count_near(CAR_CENTER, CAR_FREE_RADIUS_M) == 0:
		_man_timer.stop()
		_free_man()


func _free_man() -> void:
	_resume_home.call_deferred()
	var state := Story.state
	state.set_flag(HELPED_MAN_FLAG)
	Story.reach_milestone(MAN_MILESTONE)
	var man := piece("HomemDoCarro") as Npc
	if man == null:
		return
	await say([line(MAN_NAME, "Obrigado... obrigado. Toma, leva isso. Eu vou pro outro lado.")])
	var item := ItemCatalog.find(FLASHLIGHT)
	if item == null:
		GameLog.error("lugar", "Item da lanterna ausente do catálogo.")
	else:
		if player.survivor.backpack.add(item) == 0:
			items.drop(item, 1, player.position_m())
		Notices.post("Recebeu: %s." % ItemCatalog.name_of(FLASHLIGHT))
	await cutscene.wait(0.6)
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
	_resume_home()
	say(
		[
			you("(Segura o braço do Caio.)"),
			from(CAIO, "(Olha para você como se não te conhecesse.)")
		]
	)
