extends GameLevel
## O bairro aberto, depois do prólogo (etapa 10): a manhã do dia 2, com o grupo livre para
## andar. A história principal é a comida (o supermercado, com o Açougueiro no açougue dos
## fundos: o chefe do bairro, RF07.4); as três missões secundárias são de quem ficou
## (RF03.4), e duas delas mudam pelas escolhas do prólogo (RF13):
## - Insulina: a passageira do ônibus (Dona Cida) se o alarme a salvou; senão, o Seu Davi,
##   que conta que ninguém saiu do ônibus.
## - A bateria: o homem do carro capotado (Rogério) se foi ajudado; senão, o cunhado dele
##   (Marcão), e o Rogério anda virado entre as bombas do posto.
## - Água para a escola: a professora Nair e quatro crianças.
##
## Os infectados voltam a cada visita (o lugar não guarda quem morreu), menos nos pontos já
## limpos pela história: o posto de saúde depois da insulina, o posto de gasolina depois da
## bateria, o mercado depois do chefe.
##
## No entulho espalhado pelo bairro, a mancha sente fragmentos: três para extrair, a
## recompensa de quem explora. Um fragmento extraído não volta (a marca da história fica).

const ARRIVED_MILESTONE: StringName = &"marco_bairro"
const MAIN_START: StringName = &"missao_mercado"
const MARKET_ENTERED: StringName = &"mercado_entrou"
const BOSS_MILESTONE: StringName = &"marco_acougueiro"
const FOOD_FLAG: StringName = &"mercado_comida"
const BOSS_SEEN_FLAG: StringName = &"viu_o_acougueiro"
const BELL_FLAG: StringName = &"tocou_o_sino"
const PASSENGER_FLAG: StringName = &"passageiro_do_onibus_vivo"
const CAR_MAN_FLAG: StringName = &"ajudou_homem_do_carro"
const CAR_MAN_LEFT_FLAG: StringName = &"deixou_homem_do_carro"
const TURNED_SEEN_FLAG: StringName = &"viu_rogerio_virado"
const TURNED_DEAD_FLAG: StringName = &"rogerio_descansou"
## A janela para bater no chefe, dita antes da luta (no meio dela, nada de conversa).
const CRASH_TIP: String = "(Se ele investir e bater na parede, fica tonto. Aí é a hora.)"
const CAIO: StringName = &"caio"
const LIA: StringName = &"lia"
const BOSS_PATH: String = "res://data/enemies/acougueiro.tres"
const BOSS_TITLE: String = "O Açougueiro"
const BOSS_SPOT := Vector2(74.0, 53.6)
## Por onde chegam os chamados pelo berro: a porta do açougue e os cantos.
const ROAR_SPOTS: Array[Vector2] = [Vector2(66.0, 53.4), Vector2(80.0, 50.8), Vector2(73.8, 48.6)]
## Mais que isso de chamados vivos e o berro não traz ninguém.
const ROAR_MAX_ALIVE: int = 6
const MARKET_DOOR := Vector2(70.0, 40.0)
const BUTCHER_DOOR := Vector2(73.8, 50.4)
const COLD_ROOM := Vector2(81.4, 53.6)
const TURNED_SPOT := Vector2(21.0, 18.6)
const QUEST_XP: int = 150
const MAIN_XP: int = 200
const WATER_ID: StringName = &"garrafa_agua"
const WATER_NEEDED: int = 3
const ARRIVAL_TITLE: String = "Dia 2, manhã"
const ARRIVAL_SUBTITLE: String = "O bairro"
const TITLE_TIME: float = 3.0
## Onde fica cada passo de missão secundária, pelo marco que o conclui.
const STEP_TARGETS: Dictionary = {
	&"insulina_achada": Vector2(80.0, 1.8),
	&"insulina_entregue": Vector2(46.0, 24.4),
	&"bateria_achada": Vector2(18.0, 28.0),
	&"bateria_entregue": Vector2(9.0, 21.0),
	&"escola_agua_entregue": Vector2(16.0, 50.0),
}
## Os itens de missão guardados em armazéns: o passo "achar" conclui quando o item sai do
## armazém (`found`), e não só ao abrir (`stocked`: o estoque inicial já entrou).
const KEY_ITEMS: Array[Dictionary] = [
	{
		"storage": &"bairro_posto_geladeira",
		"item": &"insulina",
		"stocked": &"posto_geladeira_aberta",
		"found": &"insulina_achada",
	},
	{
		"storage": &"bairro_loja_estoque",
		"item": &"bateria_carro",
		"stocked": &"loja_estoque_aberto",
		"found": &"bateria_achada",
	},
]
## Onde está quem pede cada missão secundária, para a seta antes de a missão começar.
const GIVER_SPOTS: Dictionary = {
	&"insulina": Vector2(46.0, 24.4),
	&"bateria": Vector2(9.0, 21.0),
	&"escola": Vector2(16.0, 50.0),
}
## Os infectados de cada parte do bairro e o marco que a deixa limpa (vazio: sempre).
const ENCOUNTERS: Array[Dictionary] = [
	{"clear": &"", "spots": [Vector2(30.0, 10.0), Vector2(44.0, 11.0), Vector2(62.0, 9.6)]},
	{
		"clear": &"insulina_achada",
		"spots": [Vector2(66.0, 4.5), Vector2(71.0, 2.0), Vector2(76.0, 3.0), Vector2(81.0, 4.8)],
	},
	{
		"clear": &"bateria_achada",
		"spots": [Vector2(17.0, 17.0), Vector2(23.0, 22.0), Vector2(27.0, 22.6)],
	},
	{"clear": &"", "spots": [Vector2(38.0, 20.0), Vector2(55.0, 22.0)]},
	{"clear": &"", "spots": [Vector2(6.0, 42.6), Vector2(24.0, 43.0)]},
	{
		"clear": &"marco_acougueiro",
		"spots": [Vector2(67.0, 45.2), Vector2(77.0, 45.2), Vector2(73.0, 42.4)],
	},
]
## Os fragmentos no entulho: a marca gravada quando ele sai do chão, o ponto (ao lado do
## monte de entulho da cena), o tipo e o gatilho.
const RUBBLE_FRAGMENTS: Array[Dictionary] = [
	{
		"flag": &"fragmento_do_entulho_1",
		"spot": Vector2(30.0, 14.4),
		"type": EvolutionType.Kind.VIGOR,
		"trigger": Fragment.Trigger.PASSIVE,
	},
	{
		"flag": &"fragmento_do_entulho_2",
		"spot": Vector2(33.0, 42.7),
		"type": EvolutionType.Kind.SPEED,
		"trigger": Fragment.Trigger.PASSIVE,
	},
	{
		"flag": &"fragmento_do_entulho_3",
		"spot": Vector2(60.0, 35.2),
		"type": EvolutionType.Kind.STRENGTH,
		"trigger": Fragment.Trigger.ON_HIT,
	},
]
const DOG_SPOT := Vector2(50.0, 31.0)
const HORDE_CENTER := Vector2(46.0, 45.0)
const HORDE_SIZE: int = 6
const HORDE_SPREAD: float = 4.0

var _boss: Infected
var _pattern: BossPattern
var _callers: InfectedGroup = InfectedGroup.new()
var _turned: Infected
var _objective_queued: bool = false
var _rubble: Array[ItemPickup] = []


func _setup() -> void:
	(piece("EntradaDoMercado") as TriggerZone).entered.connect(_on_market_entered)
	(piece("Acougue") as TriggerZone).entered.connect(_on_butcher_door)
	(piece("PertoDoPosto") as TriggerZone).entered.connect(_on_gas_station)
	(piece("Sino") as NoiseSource).activated.connect(_on_bell)
	(piece("CamaraFria") as SupplyCache).interacted.connect(_on_cold_room)
	enemies.enemy_died.connect(_on_infected_died)


func _start() -> void:
	_cast_people()
	_migrate_key_items()
	_populate()
	_place_rubble_fragments()
	if Story.state.has_flag(BOSS_MILESTONE):
		_open_the_back()
	else:
		_spawn_boss()
	Story.state.changed.connect(_check_key_items)
	Story.state.changed.connect(_queue_objective)
	if not Story.state.has_flag(ARRIVED_MILESTONE):
		_arrive()
	_refresh_objective()


## Os fragmentos do entulho ainda no chão.
func rubble_fragments() -> Array[ItemPickup]:
	var left: Array[ItemPickup] = []
	for pickup: ItemPickup in _rubble:
		if is_instance_valid(pickup) and not pickup.is_queued_for_deletion():
			left.append(pickup)
	return left


## O chefe em jogo, ou nulo se já foi derrotado.
func boss() -> Infected:
	return _boss


func pattern() -> BossPattern:
	return _pattern


## Os chamados pelo berro do chefe.
func callers() -> InfectedGroup:
	return _callers


## O homem do carro virado, se ele foi deixado para trás no prólogo.
func turned_man() -> Infected:
	return _turned


func _companion_dialogue(companion_id: StringName) -> String:
	match companion_id:
		CAIO:
			return "caio_bairro"
		LIA:
			return "lia_bairro"
	return ""


# Quem dá cada missão depende das escolhas do prólogo (RF13).
func _on_npc_talked(npc: Npc) -> void:
	match npc.name:
		"PessoaDaIgreja":
			if _deliver(&"missao_insulina", &"insulina_entregue", &"insulina", 1):
				_reward({&"isotonico": 2}, LIA)
		"Mecanico":
			if _deliver(&"missao_bateria", &"bateria_entregue", &"bateria_carro", 1):
				_reward({WATER_ID: 2}, CAIO)
				dialogue_finished.connect(_drive_away.bind(npc), CONNECT_ONE_SHOT)
		"Nair":
			if _deliver(&"missao_escola", &"escola_agua_entregue", WATER_ID, WATER_NEEDED):
				_reward({&"analgesico": 1}, LIA)
	super(npc)


func _arrive() -> void:
	Story.state.set_flag(MAIN_START)
	Story.reach_milestone(ARRIVED_MILESTONE)
	cutscene.show_title(ARRIVAL_TITLE, ARRIVAL_SUBTITLE)
	await cutscene.wait(TITLE_TIME)
	cutscene.clear_title()
	say([from(CAIO, "A gente precisa de comida. O mercado depois da praça.")])


# A pessoa da igreja e o mecânico mudam pelas escolhas do prólogo.
func _cast_people() -> void:
	var church := piece("PessoaDaIgreja") as Npc
	if church != null and not Story.state.has_flag(PASSENGER_FLAG):
		_recast(church, &"davi", "Seu Davi", "davi")
	var mechanic := piece("Mecanico") as Npc
	if mechanic == null:
		return
	if Story.state.has_flag(&"bateria_entregue"):
		remove_piece(mechanic)
		return
	if not Story.state.has_flag(CAR_MAN_FLAG):
		_recast(mechanic, &"marcao", "Marcão", "marcao")


func _recast(npc: Npc, npc_id: StringName, display: String, dialogue_name: String) -> void:
	npc.npc_id = npc_id
	npc.display_name = display
	npc.dialogue = dialogue_name


# Os infectados de cada parte, o cão da praça e a horda do lote vazio.
func _populate() -> void:
	for encounter: Dictionary in ENCOUNTERS:
		var clear := encounter["clear"] as StringName
		if clear != &"" and Story.state.has_flag(clear):
			continue
		for spot: Vector2 in encounter["spots"]:
			enemies.spawn(common_infected, spot)
	enemies.spawn(infected_dog, DOG_SPOT)
	enemies.spawn_horde(common_infected, HORDE_CENTER, HORDE_SIZE, HORDE_SPREAD)
	var left_behind := Story.state.has_flag(CAR_MAN_LEFT_FLAG)
	if left_behind and not Story.state.has_flag(TURNED_DEAD_FLAG):
		var data := common_infected.duplicate() as InfectedData
		data.display_name = "Rogério"
		_turned = enemies.spawn(data, TURNED_SPOT)


# Cada fragmento do entulho que ainda não saiu vai para o chão, ao lado do monte.
func _place_rubble_fragments() -> void:
	for entry: Dictionary in RUBBLE_FRAGMENTS:
		var flag := entry["flag"] as StringName
		if Story.state.has_flag(flag):
			continue
		var fragment := Fragment.new(
			entry["type"] as EvolutionType.Kind, entry["trigger"] as Fragment.Trigger
		)
		var pickup := items.place(fragment.item(), 1, entry["spot"] as Vector2)
		if pickup == null:
			continue
		# Ligado depois do `ItemField`: quando este sinal chega, a extração já aconteceu.
		pickup.collect_requested.connect(_on_rubble_extracted.bind(flag))
		_rubble.append(pickup)


# Extraído por inteiro (o nó sai), o fragmento não volta mais.
func _on_rubble_extracted(pickup: ItemPickup, _by: Player, flag: StringName) -> void:
	if pickup.is_queued_for_deletion():
		Story.state.set_flag(flag)


func _spawn_boss() -> void:
	var source := load(BOSS_PATH) as InfectedData if ResourceLoader.exists(BOSS_PATH) else null
	if source == null:
		GameLog.error("bairro", "Chefe ausente: %s." % BOSS_PATH)
		return
	# Os ataques trocam os números do golpe: o chefe precisa de dados só dele.
	_boss = enemies.spawn(source.duplicate() as InfectedData, BOSS_SPOT)
	if _boss == null:
		return
	_pattern = BossPattern.new()
	add_child(_pattern)
	_pattern.bind(_boss, noise)
	_pattern.roared.connect(_on_roared)
	_pattern.crashed.connect(_on_crashed)
	_boss.hit_taken.connect(_on_boss_hit, CONNECT_ONE_SHOT)


# Na primeira entrada no mercado, antes do chefe, a Lia sente o cheiro: uma conversa, uma
# vez só (o marco fica na história).
func _on_market_entered(_by: Player) -> void:
	var first := not Story.state.has_flag(MARKET_ENTERED)
	Story.state.set_flag(MARKET_ENTERED)
	if first and not Story.state.has_flag(BOSS_MILESTONE):
		say([from(LIA, "Esse cheiro. Vem do fundo.")])


# Na porta do açougue, o chefe aparece. Na primeira vez, uma conversa antes da luta: quem
# ele era e a janela para bater (quando a investida acaba na parede).
func _on_butcher_door(_by: Player) -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.brain.is_dead():
		return
	var first := not Story.state.has_flag(BOSS_SEEN_FLAG)
	_show_boss_bar()
	if first:
		say([from(CAIO, "É o seu Tonho. Do açougue."), you(CRASH_TIP)])


func _on_boss_hit(_result: InfectedBrain.HitResult) -> void:
	_show_boss_bar()


func _show_boss_bar() -> void:
	Story.state.set_flag(BOSS_SEEN_FLAG)
	if hud.boss_text().is_empty() and is_instance_valid(_boss) and not _boss.brain.is_dead():
		hud.show_boss(_boss, BOSS_TITLE)


# O berro traz mais infectados pelas portas do açougue, até um limite vivo.
func _on_roared(_at_m: Vector2, count: int) -> void:
	camera.shake(player.combat.hurt_shake)
	for index: int in count:
		if _callers.alive() >= ROAR_MAX_ALIVE:
			return
		_callers.add(enemies.spawn(common_infected, ROAR_SPOTS[index % ROAR_SPOTS.size()]))


# A fase 2 e a batida na parede só aparecem na luta (a velocidade e o tremor), sem
# conversa no meio dela.
func _on_crashed() -> void:
	camera.shake(player.combat.charged_shake)


func _on_infected_died(infected: Infected) -> void:
	if infected == _boss:
		_boss_defeated()
	elif infected == _turned:
		Story.state.set_flag(TURNED_DEAD_FLAG)
		say([you("(Desculpa.)")])


func _boss_defeated() -> void:
	Story.reach_milestone(BOSS_MILESTONE)
	# O nó do chefe volta à reserva dos infectados e pode ser outro depois: esquece.
	_boss = null
	if is_instance_valid(_pattern):
		_pattern.queue_free()
	_pattern = null
	_open_the_back()
	say([from(CAIO, "...Linguiça todo sábado, cara.")])


# Sem o chefe, o fundo do mercado vira ponto de descanso e a câmara fria abre.
func _open_the_back() -> void:
	(piece("CamaraFria") as SupplyCache).enabled = true
	(piece("FundoDoMercado") as RestPoint).enabled = true


func _on_cold_room(_by: Player) -> void:
	if Story.state.has_flag(FOOD_FLAG) and not Story.state.has_flag(&"xp_mercado"):
		Story.state.set_flag(&"xp_mercado")
		player.gain_experience(MAIN_XP)


func _on_gas_station(_by: Player) -> void:
	if not is_instance_valid(_turned) or _turned.brain.is_dead():
		return
	if Story.state.has_flag(TURNED_SEEN_FLAG):
		return
	Story.state.set_flag(TURNED_SEEN_FLAG)
	say(
		[
			from(CAIO, "Camisa azul. Aquele é..."),
			you("(O homem do carro. Eu segurei o braço do Caio.)"),
		]
	)


func _on_bell() -> void:
	Story.state.set_flag(BELL_FLAG)


# Entrega `count` de `item_id` a quem pediu, se a missão está no passo de entregar e o
# grupo tem o bastante. Devolve verdadeiro se entregou.
func _deliver(
	start_flag: StringName, done_flag: StringName, item_id: StringName, count: int
) -> bool:
	var state := Story.state
	if not state.has_flag(start_flag) or state.has_flag(done_flag):
		return false
	var group := party.survivors()
	var held := 0
	for survivor: Survivor in group:
		held += survivor.backpack.count_of(item_id)
	if held < count:
		return false
	var left := count
	for survivor: Survivor in group:
		left -= survivor.backpack.remove_item(item_id, left)
		if left <= 0:
			break
	state.set_flag(done_flag)
	var item := ItemCatalog.find(item_id)
	Notices.post("Entregue: %s" % (item.display_name if item != null else String(item_id)))
	return true


# A recompensa de uma missão (`rewards`: id do item -> quantidade): os itens nas mochilas
# (o que não couber vai ao chão), experiência (RF09) e a confiança de quem gostou de ajudar.
func _reward(rewards: Dictionary, companion: StringName) -> void:
	for item_id: StringName in rewards:
		var count := rewards[item_id] as int
		var item := ItemCatalog.find(item_id)
		if item == null:
			GameLog.error("bairro", "Recompensa com item desconhecido: '%s'." % item_id)
			continue
		var left := count - items.give(item, count, player)
		if left > 0:
			items.drop(item, left, player.position_m())
	player.gain_experience(QUEST_XP)
	if party.member(companion) != null:
		Story.state.add_trust(companion, 1)


# Com a bateria, o mecânico vai embora de carro.
func _drive_away(_dialogue_id: StringName, npc: Npc) -> void:
	if not is_instance_valid(npc):
		return
	npc.set_talkable(false)
	await npc.walk_to(npc.position_m() + Vector2(4.0, 0.0))
	remove_piece(npc)


# Um item de missão que saiu do armazém foi achado. O(itens de missão).
func _check_key_items() -> void:
	var state := Story.state
	for key: Dictionary in KEY_ITEMS:
		var found := key["found"] as StringName
		if state.has_flag(found) or not state.has_flag(key["stocked"] as StringName):
			continue
		if state.storage(key["storage"] as StringName).count_of(key["item"] as StringName) == 0:
			state.set_flag(found)


# Saves de antes dos armazéns: quem já achou o item não recebe outro no armazém.
func _migrate_key_items() -> void:
	var state := Story.state
	for key: Dictionary in KEY_ITEMS:
		if state.has_flag(key["found"] as StringName):
			state.set_flag(key["stocked"] as StringName)


func _queue_objective() -> void:
	if _objective_queued:
		return
	_objective_queued = true
	_refresh_objective.call_deferred()


# O objetivo segue a história principal; terminada, a primeira missão secundária em curso.
func _refresh_objective() -> void:
	_objective_queued = false
	var state := Story.state
	if not state.has_flag(MARKET_ENTERED):
		_aim(&"achar_comida", "Ache comida: o supermercado, depois da praça.", MARKET_DOOR)
	elif not state.has_flag(BOSS_MILESTONE):
		_aim(
			&"derrotar_o_acougueiro",
			"Derrote o que se mexe no açougue, no fundo do mercado.",
			BUTCHER_DOOR
		)
	elif not state.has_flag(FOOD_FLAG):
		_aim(&"pegar_a_comida", "Pegue a comida da câmara fria.", COLD_ROOM)
	else:
		_aim_side_quest()


func _aim_side_quest() -> void:
	for quest: QuestData in QuestLog.all():
		if quest.main or QuestLog.status(quest, Story.state) != QuestLog.Status.ACTIVE:
			continue
		for index: int in quest.step_flags.size():
			var flag := StringName(quest.step_flags[index])
			if not Story.state.has_flag(flag):
				_aim(flag, quest.step_texts[index], STEP_TARGETS.get(flag, Vector2.INF))
				return
	if QuestLog.side_done(Story.state) >= QuestLog.side_total():
		Story.set_objective(Objective.new(&"bairro_quieto", "O bairro está quieto. Por enquanto."))
	else:
		_aim(&"ajudar_o_bairro", "Ajude quem ficou no bairro.", _next_giver_spot())


# Onde está quem ainda não pediu ajuda, na ordem do diário; sem ninguém, sem seta.
func _next_giver_spot() -> Vector2:
	for quest: QuestData in QuestLog.all():
		if quest.main or QuestLog.status(quest, Story.state) != QuestLog.Status.NOT_STARTED:
			continue
		if GIVER_SPOTS.has(quest.id):
			return GIVER_SPOTS[quest.id] as Vector2
	return Vector2.INF


func _aim(objective_id: StringName, text: String, target_m: Vector2) -> void:
	var objective := Objective.new(objective_id, text)
	if target_m != Vector2.INF:
		objective.at(target_m)
	Story.set_objective(objective)
