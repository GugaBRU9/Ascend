extends GameLevel
## Cena 9, partes 3 e 4: a farmácia da esquina, no amanhecer do dia 1.
##
## A porta de vidro estourada, metade das prateleiras vazias. Cada um tem uma mochila com
## espaço limitado e o jogador decide o que vai em cada uma. Depois de alguns itens, um
## motor: os saqueadores. Entregar uma mochila, negociar (a confiança do Caio decide o que
## eles levam) ou resistir (o tiro traz a horda mais cedo e maior). Em qualquer caminho, a
## horda vem; o garoto é alcançado e o mais velho arranca sem ele. O Caio grita "Fundos!",
## o grupo atravessa o estoque e, no beco, um infectado agarra o braço do Caio. O jogador
## acaba com ele, mas o Caio fica com três arranhões no antebraço.
##
## As máscaras PFF2 não ficam na mochila: quem as pega põe no rosto, uma para cada um do
## grupo, por causa do pó que ainda está no ar.

const DIALOGUE: StringName = &"saqueadores"
const COLLECT: StringName = &"pegar_suprimentos"
const ESCAPE: StringName = &"fugir_pelos_fundos"
const SAVE_CAIO: StringName = &"salvar_o_caio"
const RUN: StringName = &"correr"
const ARRIVED_MILESTONE: StringName = &"marco_farmacia"
const LOOTERS_MILESTONE: StringName = &"marco_saqueadores"
const LOOTERS_GONE_FLAG: StringName = &"saqueadores_partiram"
const SHOT_FLAG: StringName = &"saqueadores_tiro"
const TOOK_BACKPACK_FLAG: StringName = &"saqueadores_levaram_mochila"
const TOOK_WATER_FLAG: StringName = &"saqueadores_levaram_agua"
const SCRATCHED_FLAG: StringName = &"caio_arranhado"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const ALLEY_INFECTED_PATH: String = "res://data/enemies/infectado_do_beco.tres"
## Quantas prateleiras abertas até o motor; ou o tempo da coleta, em segundos.
const PICKS_BEFORE_ENGINE: int = 3
const COLLECT_TIME: float = 45.0
const TRUCK_START := Vector2(40.0, 2.0)
const TRUCK_STOP := Vector2(13.5, 2.0)
const TRUCK_GONE := Vector2(-6.0, 2.0)
const LOOTER_SPOTS: Dictionary = {
	"Barba": Vector2(13.5, 6.2), "Cano": Vector2(12.4, 5.9), "Garoto": Vector2(14.6, 5.9)
}
## De onde a horda sai: casas, carros e esquinas da rua da farmácia.
const HORDE_SPOTS: Array[Vector2] = [Vector2(1.5, 2.0), Vector2(34.0, 2.0), Vector2(26.0, 1.0)]
const HORDE_GROUPS: int = 2
const HORDE_SIZE: int = 6
const HORDE_DELAY: float = 4.0
## Com o tiro: mais cedo e maior.
const SHOT_HORDE_GROUPS: int = 3
const SHOT_HORDE_SIZE: int = 8
const SHOT_HORDE_DELAY: float = 0.5
const HORDE_SPREAD: float = 1.6
const CAIO_IN_THE_ALLEY := Vector2(11.0, 19.8)
const GRAB_OFFSET := Vector2(0.9, 0.2)
const MASK: StringName = &"mascara_pff2"
const MASKS_FLAG: StringName = &"usando_pff2"
const MASK_LINE: String = "Põe. O pó ainda tá no ar."
const PACK_TIP: String = "Cada mochila tem espaço limitado. Passe itens para o Caio e a Lia."

var _picks: int = 0
var _engine_started: bool = false
var _grabbed: bool = false
var _grabber: Infected
var _collect_timer: Timer
var _horde: Array[Horde] = []


func _setup() -> void:
	for node: Node in get_node("Pontos").get_children():
		if node is SupplyCache:
			(node as SupplyCache).interacted.connect(_on_pick)
	for noise_name: String in ["Motor", "Tiro"]:
		(piece(noise_name) as NoiseSource).interactable.enabled = false
	(piece("Beco") as TriggerZone).entered.connect(_on_alley)
	(piece("Mascaras") as SupplyCache).interacted.connect(_on_masks)
	enemies.enemy_died.connect(_on_infected_died)
	_collect_timer = Timer.new()
	_collect_timer.one_shot = true
	_collect_timer.wait_time = COLLECT_TIME
	_collect_timer.timeout.connect(_engine)
	add_child(_collect_timer)


func _start() -> void:
	var state := Story.state
	if state.has_flag(SCRATCHED_FLAG):
		_open_back_door()
		_aim(RUN, "Corra.", "SaidaDoBeco")
		return
	if state.has_flag(LOOTERS_GONE_FLAG):
		_engine_started = true
		_open_back_door()
		_spawn_horde(state.has_flag(SHOT_FLAG))
		_aim(ESCAPE, "Fuja pelos fundos.", "Beco")
		return
	if not state.has_flag(ARRIVED_MILESTONE):
		Story.reach_milestone(ARRIVED_MILESTONE)
		SpeechBubble.say_on(player, "A porta de vidro estourada. Alguém chegou antes.", 3.0)
	# As prateleiras são armazéns: abrir não basta, é preciso passar os itens para a mochila.
	var shelf := piece("Curativos") as Node2D
	var collect := Objective.new(
		COLLECT, "Abra as prateleiras e passe remédios e água para a mochila."
	)
	Story.set_objective(
		collect.at(shelf.global_position / GameConfig.PX_PER_M) if shelf else collect
	)
	Notices.post(PACK_TIP)
	_collect_timer.start()


## Diz se o motor já foi ouvido (a coleta acabou).
func engine_started() -> bool:
	return _engine_started


## Os grupos da horda que vem para a farmácia.
func horde() -> Array[Horde]:
	return _horde


## O infectado do beco, enquanto está vivo.
func grabber() -> Infected:
	return _grabber


func _on_pick(_by: Player) -> void:
	if _engine_started:
		return
	_picks += 1
	if _picks < PICKS_BEFORE_ENGINE:
		return
	# O motor espera a tela da prateleira fechar: dá para pegar o que se veio buscar.
	if menus.storage.is_open():
		await menus.storage.closed
	_engine()


# Depois da prateleira de máscaras: cada um do grupo põe uma no rosto, uma vez só.
func _on_masks(_by: Player) -> void:
	if menus.storage.is_open():
		await menus.storage.closed
	wear_masks()


## Põe as máscaras PFF2 da mochila do protagonista no rosto do grupo, uma por pessoa, uma
## vez só. Devolve quantas foram usadas. O(g).
func wear_masks() -> int:
	var state := Story.state
	var backpack := player.survivor.backpack
	if state.has_flag(MASKS_FLAG) or backpack.count_of(MASK) == 0:
		return 0
	var worn := mini(backpack.count_of(MASK), party.survivors().size())
	backpack.remove_item(MASK, worn)
	state.set_flag(MASKS_FLAG)
	Notices.post("O grupo põe as máscaras PFF2.")
	var lia := party.member(LIA)
	if lia != null:
		SpeechBubble.say_on(lia, MASK_LINE, 2.6)
	return worn


# Um motor, perto: a caminhonete prata para na porta.
func _engine() -> void:
	if _engine_started:
		return
	_engine_started = true
	_collect_timer.stop()
	cutscene.set_control(false)
	var lia := party.member(LIA)
	SpeechBubble.say_on(lia if lia != null else player, "Shh. Um motor.", 2.0)
	var truck := piece("Caminhonete") as Node2D
	truck.position = TRUCK_START * GameConfig.PX_PER_M
	var arrive := create_tween()
	arrive.tween_property(truck, "position", TRUCK_STOP * GameConfig.PX_PER_M, 2.4)
	await arrive.finished
	for looter_name: String in LOOTER_SPOTS:
		var looter := piece(looter_name) as Npc
		looter.position = TRUCK_STOP * GameConfig.PX_PER_M
		looter.visible = true
		looter.walk_to(LOOTER_SPOTS[looter_name] as Vector2)
	await cutscene.wait(2.2)
	await talk(DIALOGUE)
	_resolve_looters()
	await _looters_leave()


# O que os saqueadores levam, pela escolha.
func _resolve_looters() -> void:
	var state := Story.state
	var survivors := party.survivors()
	if state.chose(DIALOGUE, &"entregar"):
		_take_backpack(_given_backpack(survivors))
	elif state.chose(DIALOGUE, &"negociar"):
		if state.trust_level(CAIO) != StoryState.TrustLevel.LOW:
			Looting.take_water(survivors)
			state.set_flag(TOOK_WATER_FLAG)
			Notices.post("Os saqueadores levaram a água.")
		else:
			_take_backpack(Looting.fullest(survivors))
	elif state.chose(DIALOGUE, &"resistir"):
		state.set_flag(SHOT_FLAG)
		(piece("Tiro") as NoiseSource).activate()
		camera.shake(DEBRIS_SHAKE)
	state.set_flag(LOOTERS_GONE_FLAG)
	Story.reach_milestone(LOOTERS_MILESTONE)


# A mochila que o jogador escolheu entregar; a dele se a escolha não se acha.
func _given_backpack(survivors: Array[Survivor]) -> Survivor:
	var state := Story.state
	var wanted: StringName = Player.SURVIVOR_ID
	if state.chose(DIALOGUE, &"a_do_caio"):
		wanted = CAIO
	elif state.chose(DIALOGUE, &"a_da_lia"):
		wanted = LIA
	for survivor: Survivor in survivors:
		if survivor.id == wanted:
			return survivor
	return survivors[0] if not survivors.is_empty() else null


func _take_backpack(survivor: Survivor) -> void:
	if survivor == null:
		GameLog.warning("lugar", "Saqueadores sem mochila para levar.")
		return
	Looting.take_all(survivor.backpack)
	Story.state.set_flag(TOOK_BACKPACK_FLAG)
	var whose := (
		"a sua mochila"
		if survivor.id == Player.SURVIVOR_ID
		else "a mochila de %s" % survivor.display_name
	)
	Notices.post("Os saqueadores levaram %s." % whose)


# O motor e as vozes atraem a horda. O Caio grita "Fundos!" e o controle volta logo: a
# horda chega com o jogador já correndo. Enquanto isso, o garoto atira até o revólver
# estalar vazio e é alcançado antes da caminhonete; o mais velho arranca sem ele.
func _looters_leave() -> void:
	var shot := Story.state.has_flag(SHOT_FLAG)
	(piece("Motor") as NoiseSource).activate()
	for looter_name: String in ["Barba", "Cano"]:
		(piece(looter_name) as Npc).walk_to(TRUCK_STOP, 3.4)
	var boy := piece("Garoto") as Npc
	boy.walk_to(TRUCK_STOP + Vector2(3.0, 0.0), 1.6)
	await cutscene.wait(1.0)
	var caio := party.member(CAIO)
	SpeechBubble.say_on(
		caio if caio != null else player, "Fundos! Toda farmácia tem porta nos fundos!", 3.0
	)
	_open_back_door()
	if caio != null:
		caio.guide_to(CAIO_IN_THE_ALLEY)
	_aim(ESCAPE, "Fuja pelos fundos, pelo estoque.", "Beco")
	cutscene.set_control(true)
	await cutscene.wait(SHOT_HORDE_DELAY if shot else HORDE_DELAY)
	_spawn_horde(shot)
	boy.say("(Atira na direção deles. O revólver estala vazio.)")
	await cutscene.wait(1.6)
	for looter_name: String in ["Barba", "Cano"]:
		(piece(looter_name) as Npc).visible = false
	var leave := create_tween()
	leave.tween_property(
		piece("Caminhonete") as Node2D, "position", TRUCK_GONE * GameConfig.PX_PER_M, 2.0
	)
	SpeechBubble.say_on(boy, "Espera! ESPERA!", 1.6)
	await cutscene.wait(1.2)
	remove_piece(boy)
	Notices.post("Eles alcançam o garoto antes da caminhonete.")


func _spawn_horde(shot: bool) -> void:
	if not _horde.is_empty():
		return
	var groups := SHOT_HORDE_GROUPS if shot else HORDE_GROUPS
	var size := SHOT_HORDE_SIZE if shot else HORDE_SIZE
	for index: int in mini(groups, HORDE_SPOTS.size()):
		var group := enemies.spawn_horde(common_infected, HORDE_SPOTS[index], size, HORDE_SPREAD)
		if group != null:
			_horde.append(group)


func _open_back_door() -> void:
	var door := piece("PortaDosFundos")
	if door == null:
		return
	remove_piece(door)
	refresh_paths()


# No beco: um infectado sai de trás da caçamba e agarra o braço do Caio.
func _on_alley(_by: Player) -> void:
	if _grabbed or not Story.state.has_flag(LOOTERS_GONE_FLAG):
		return
	if Story.state.has_flag(SCRATCHED_FLAG):
		return
	_grabbed = true
	var caio := party.member(CAIO)
	if caio == null:
		_scratched(null)
		return
	cutscene.set_control(false)
	caio.stop_guiding()
	_set_companions_fighting(false)
	_grabber = enemies.spawn(_load_infected(ALLEY_INFECTED_PATH), caio.position_m() + GRAB_OFFSET)
	SpeechBubble.say_on(caio, "AAH! ME SOLTA!", 2.0)
	await cutscene.wait(0.8)
	cutscene.set_control(true)
	if _grabber == null:
		_scratched(caio)
		return
	Story.set_objective(
		Objective.new(SAVE_CAIO, "Tire ele de cima do Caio.").at(_grabber.position_m())
	)


func _on_infected_died(infected: Infected) -> void:
	if infected == _grabber and _grabber != null:
		_grabber = null
		_scratched(party.member(CAIO))


# Três arranhões compridos no antebraço. Ninguém fala nada. O grupo corre.
func _scratched(caio: Companion) -> void:
	Story.state.set_flag(SCRATCHED_FLAG)
	_set_companions_fighting(true)
	if caio != null:
		if caio.survivor.injuries.add(Injury.Kind.SCRATCH):
			Notices.post(Injury.notice(caio.survivor.display_name, Injury.Kind.SCRATCH))
		SpeechBubble.say_on(caio, "(Olha o braço. Três arranhões compridos.)", 2.6)
		var exit := piece("SaidaDoBeco") as Node2D
		caio.guide_to(exit.global_position / GameConfig.PX_PER_M)
	_aim(RUN, "Corra.", "SaidaDoBeco")


func _set_companions_fighting(value: bool) -> void:
	for member: Companion in party.members():
		member.fights = value


func _aim(objective_id: StringName, text: String, piece_name: String) -> void:
	var target := (piece(piece_name) as Node2D).global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(objective_id, text).at(target))
