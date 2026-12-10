class_name GameLevel
extends Node2D
## A base de todo lugar jogável: monta os sistemas comuns (protagonista, grupo, infectados,
## barulho, caminhos, itens, HUD, menus, diálogos, salvamento e as cenas sem controle) e
## liga as peças do cenário que estão na cena (RF03.5).
##
## Cada lugar é uma cena feita à mão no editor, com este script (ou um que o estende) na
## raiz. As peças ficam como filhos: `Block`, `Ground`, `EntryPoint`, `Exit`, `Npc`,
## `TriggerZone`, `PointOfInterest`, `RestPoint`, `CraftStation`, `SupplyCache`,
## `Workbench`, `WaterTap` e `NoiseSource`. O roteiro da cena fica no script que estende
## este, nos ganchos `_setup` (antes de aplicar o save) e `_start` (depois).
##
## O grupo vem do save pendente (carregar ou trocar de lugar) ou, numa partida nova, dos
## marcos `PARTY_FLAGS` da história.

## Emitido quando uma conversa (de `talk`, de `say` ou de uma peça do cenário) termina.
signal dialogue_finished(dialogue_id: StringName)
## Emitido quando o grupo parte para outro lugar, antes de a cena trocar.
signal place_change_requested(place: StringName, entry: StringName)

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const COMPANION_PATHS: Dictionary = {
	&"caio": "res://data/companions/caio.tres",
	&"lia": "res://data/companions/lia.tres",
}
## Quem está no grupo numa partida nova: o marco da história que põe cada companheiro.
const PARTY_FLAGS: Dictionary = {&"caio": &"grupo_caio", &"lia": &"grupo_lia"}
## Onde os companheiros aparecem em volta do protagonista, em metros.
const COMPANION_OFFSETS: Array[Vector2] = [Vector2(-1.2, 0.8), Vector2(1.2, 0.8)]
const END_FADE: float = 0.8
const END_TITLE: String = "Fim do trecho jogável"
const END_SUBTITLE: String = "O prólogo continua (%s) na próxima entrega."
## Tremor da câmera quando um pedaço do teto cai, em metros.
const DEBRIS_SHAKE: float = 0.22
## Os grupos da cena onde ficam as peças com que se interage, na ordem da busca de `piece`.
const PIECE_GROUPS: Array[String] = ["Pontos", "Gente"]
## O que ele diz ao apertar o ataque de mão vazia, na primeira vez em cada lugar.
const EMPTY_HANDS_LINE: String = "De mão vazia, não."
## O nome das conversas escritas no roteiro (`say`), no sinal de quando terminam.
const SPEECH_ID: StringName = &"fala"
const COMMON_INFECTED_PATH: String = "res://data/enemies/infectado_comum.tres"
const INFECTED_DOG_PATH: String = "res://data/enemies/cao_infectado.tres"

## O lugar desta cena em `Places`, gravado nos saves.
@export var place_id: StringName = &""
## O nome do lugar, na lista de espaços de salvamento.
@export var place_name: String = ""
## A área andável, em metros, a partir de (0, 0): os caminhos dos infectados e o limite de
## uma posição salva.
@export var size_m: Vector2 = Vector2(40.0, 24.0)
## Lugar de paz (em casa, na faculdade, antes do clarão): o protagonista não ataca.
@export var peaceful: bool = false
## Cena só de assistir (a abertura a frio do Novo jogo): não salva, não conta como lugar
## visitado e fica sem HUD, sem menus e sem controle.
@export var cinematic: bool = false

## Desligado nos testes, para a troca de lugar só preparar o save e avisar, sem trocar a
## cena de quem roda os testes.
var acts_on_travel: bool = true
var player: Player
var camera: FollowCamera
var enemies: EnemyField
var noise: NoiseBus
var navigator: Navigator
var party: Party
var items: ItemField
var dialogue_box: DialogueBox
## A fila das conversas: cada uma abre a caixa (o jogo para) na sua vez.
var conversations: ConversationQueue
var menus: GameMenus
var director: SaveDirector
var hud: GameHud
var cutscene: Cutscene
## Verdadeiro quando o lugar abriu de um save (carregado ou troca de lugar): o roteiro não
## repete a abertura e respeita o que a história já guardou.
var from_save: bool = false
## A entrada por onde o grupo chegou de outro lugar, ou vazio.
var arrival_entry: StringName = &""
var common_infected: InfectedData
var infected_dog: InfectedData

# Diálogos já lidos, por nome, para cada arquivo ser conferido uma vez só.
var _dialogues: Dictionary = {}
# Sorteio dos fragmentos que os infectados deixam.
var _drop_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _changing_place: bool = false
var _furniture: Array[PushableFurniture] = []
var _barricades: Array[Barricade] = []
var _rest_points: Array[RestPoint] = []
# O que não muda no retrato do lugar para a aba Mapa, montado na primeira abertura.
var _map_layout: PlaceMap
# Ele já disse neste lugar que está de mão vazia: a conversa não volta a cada aperto.
var _refusal_said: bool = false
# Até quando a dica fixa fica na tela (`teach`): ela sai quando isto devolve verdadeiro.
var _hint_done: Callable = Callable()


func _ready() -> void:
	_build_layout()
	var pending := Session.peek_pending()
	from_save = pending != null
	arrival_entry = pending.entry if pending != null else &""
	common_infected = _load_infected(COMMON_INFECTED_PATH)
	infected_dog = _load_infected(INFECTED_DOG_PATH)
	_build_systems()
	_wire(self)
	_link_barricades()
	_build_party()
	_setup()
	if cinematic:
		_hold_still()
	else:
		director.begin()
		# Depois do save aplicado: a história carregada já traz as visitas de antes.
		Story.state.visit(place_id, place_name)
	_apply_awakening(is_awake())
	player.armed = Crowbar.is_held(place_id, Story.state)
	player.combat_enabled = can_fight()
	_start()
	GameLog.info("lugar", "Lugar carregado: %s." % _display_name())


## Diz se a mancha já despertou (Awakening): antes disso, nada de experiência, nível,
## fragmentos nem aba Evolução.
func is_awake() -> bool:
	return Awakening.is_awake(place_id, Story.state)


## A mancha desperta (terraço): marca a história e libera a aba Evolução.
func awaken() -> void:
	Story.state.set_flag(Awakening.FLAG)
	_apply_awakening(true)


## Mostra a dica fixa `text`, com o botão, até `done` devolver verdadeiro (conferido a cada
## quadro): um verbo básico fica na tela até o jogador usá-lo. Uma dica nova troca a de
## antes. O(1) por quadro.
func teach(text: String, done: Callable) -> void:
	if not done.is_valid():
		GameLog.error("lugar", "Dica sem condição de fim: '%s'." % text)
		return
	if done.call():
		return
	_hint_done = done
	hud.hint().hold(text)


## Diz se uma dica fixa está na tela.
func is_teaching() -> bool:
	return _hint_done.is_valid()


## Tira a dica fixa da tela antes da hora.
func stop_teaching() -> void:
	_hint_done = Callable()
	hud.hint().clear()


func _process(_delta: float) -> void:
	if _hint_done.is_valid() and _hint_done.call():
		stop_teaching()


## Diz se o protagonista pode atacar aqui: fora dos lugares de paz e com o pé de cabra.
func can_fight() -> bool:
	return not peaceful and player.armed


## O protagonista pega o pé de cabra (estacionamento): marca a história e liga o ataque,
## fora dos lugares de paz.
func arm() -> void:
	Story.state.set_flag(Crowbar.FLAG)
	player.armed = true
	player.combat_enabled = can_fight()


## Abre o diálogo `dialogue_name` de `data/dialogues` (o jogo para enquanto ele dura).
## Devolve o sinal de quando ele terminar, para o roteiro esperar; com outra conversa
## aberta, ele espera a vez. Um arquivo com problema não abre nada (os problemas ficam no
## log) e o sinal sai no quadro seguinte, para o roteiro não ficar preso.
func talk(dialogue_name: String) -> Signal:
	var dialogue := _dialogue(dialogue_name)
	var dialogue_id := dialogue.id if dialogue != null else StringName(dialogue_name)
	return conversations.enqueue(dialogue, dialogue_id)


## Abre uma conversa com as falas `lines`, escritas no roteiro (o jogo para enquanto ela
## dura). Devolve o sinal de quando ela terminar, para o roteiro esperar com `await`; com
## outra conversa aberta, ela espera a vez. Falas nulas ficam de fora; sem nenhuma, o sinal
## sai no quadro seguinte. Monte as falas com `you`, `from` e `line`.
func say(lines: Array[DialogueLine], dialogue_id: StringName = SPEECH_ID) -> Signal:
	return conversations.enqueue(DialogueScript.from_lines(dialogue_id, lines), dialogue_id)


## Uma fala do protagonista, com o mesmo rótulo dos arquivos de diálogo.
func you(text: String) -> DialogueLine:
	return DialogueLine.of(Player.SURVIVOR_NAME, text)


## Uma fala do companheiro `companion_id`, se ele está no grupo. Sem ele, quem diz é o
## protagonista (com `or_you`) ou ninguém: a fala sai nula e a conversa a pula.
func from(companion_id: StringName, text: String, or_you: bool = false) -> DialogueLine:
	var member := party.member(companion_id)
	if member != null:
		return DialogueLine.of(member.data.display_name, text)
	return you(text) if or_you else null


## Uma fala de alguém de fora do grupo, pelo nome que aparece na caixa; `who` vazio é
## narração.
func line(who: String, text: String) -> DialogueLine:
	return DialogueLine.of(who, text)


## Leva o grupo à entrada `entry` do lugar `place`, como está (vida, mochilas, história).
## Falso se o lugar não existe ou se já está trocando.
func go_to(place: StringName, entry: StringName = EntryPoint.START) -> bool:
	var path := Places.path_of(place)
	if path.is_empty():
		GameLog.error("lugar", "Lugar desconhecido: '%s'." % place)
		return false
	if _changing_place:
		return false
	_changing_place = true
	Session.hand_over(director.capture_for_travel(place, entry))
	place_change_requested.emit(place, entry)
	if not acts_on_travel:
		return true
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		_changing_place = false
		Session.take_pending()
		GameLog.error("lugar", "Não foi possível abrir %s (erro %d)." % [path, error])
		return false
	return true


## Põe um companheiro no grupo, ao lado do protagonista, e marca a história. Devolve o
## companheiro (o que já estava, se estava).
func join_party(companion_id: StringName) -> Companion:
	var flag := PARTY_FLAGS.get(companion_id, &"") as StringName
	if flag != &"":
		Story.state.set_flag(flag)
	var present := party.member(companion_id)
	if present != null:
		return present
	return _add_companion(companion_id, party.members().size())


## Acha uma peça do cenário pelo nome do nó. Procura primeiro nos grupos de peças com que
## se interage (`Pontos` e `Gente`), porque um móvel ou um pedaço de chão pode ter o mesmo
## nome (a porta desenhada e a saída por ela); depois, em qualquer nível da cena.
func piece(node_name: String) -> Node:
	for group_name: String in PIECE_GROUPS:
		var group := get_node_or_null(group_name)
		if group != null:
			var found := group.find_child(node_name, true, false)
			if found != null:
				return found
	return find_child(node_name, true, false)


## Troca a pessoa `npc` por um infectado `data` no mesmo lugar: alguém que vira diante do
## grupo. Devolve o infectado (nulo se não houve vaga).
func turn_infected(npc: Npc, data: InfectedData) -> Infected:
	if npc == null or not is_instance_valid(npc):
		return null
	var at := npc.position_m()
	remove_piece(npc)
	return enemies.spawn(data, at)


## Tira uma peça da cena na hora (a busca por nome já não a acha) e a libera depois.
func remove_piece(node: Node) -> void:
	if node != null and is_instance_valid(node) and node.get_parent() != null:
		node.get_parent().remove_child(node)
		node.queue_free()
		_map_layout = null


## O retrato do lugar para a aba Mapa: o cenário, os pontos de descanso já descobertos, o
## objetivo e o protagonista. O cenário é lido da cena uma vez (O(n) nos nós) e guardado.
func place_map() -> PlaceMap:
	if _map_layout == null:
		_map_layout = PlaceMap.new()
		_map_layout.place_name = _display_name()
		_map_layout.size_m = size_m
		_draw_on_map(self, _map_layout)
	var map := _map_layout.layout_copy()
	map.player_m = player.position_m()
	if Story.objective != null and Story.objective.has_target:
		map.set_objective(Story.objective.target_m)
	for point: RestPoint in _rest_points:
		if is_instance_valid(point) and director.is_discovered(point.point_id):
			map.add_rest_point(point.display_name, point.global_position / GameConfig.PX_PER_M)
	return map


## Remonta o mapa de caminhos no próximo passo de física, depois que o cenário mudou (uma
## porta aberta, móveis afastados). O(células), uma vez.
func refresh_paths() -> void:
	await get_tree().physics_frame
	if is_instance_valid(navigator):
		navigator.rebuild()


## Fecha o trecho jogável: a tela escurece com o aviso de que o prólogo continua na
## próxima entrega. Vale para uma saída para um lugar que ainda não existe.
func end_of_stretch(next_place: String) -> void:
	if _changing_place:
		return
	_changing_place = true
	cutscene.set_control(false)
	await cutscene.fade_out(END_FADE)
	cutscene.show_title(END_TITLE, END_SUBTITLE % next_place)
	GameLog.info("lugar", "Fim do trecho jogável: falta '%s'." % next_place)


## Gancho: monta peças por código antes dos sistemas (a sala de testes usa).
func _build_layout() -> void:
	pass


## Gancho: o roteiro da cena, antes de aplicar o save pendente.
func _setup() -> void:
	pass


## Gancho: o roteiro da cena, depois de aplicar o save (o grupo já está no lugar certo).
func _start() -> void:
	pass


## Gancho: o que o protagonista diz ao tentar atacar de mão vazia. Vazio: nada.
func _empty_hands_line() -> String:
	return EMPTY_HANDS_LINE


## Gancho: quem do grupo está aqui numa partida nova. Por padrão, pelos marcos da história.
func _party_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for companion_id: StringName in PARTY_FLAGS:
		if Story.state.has_flag(PARTY_FLAGS[companion_id] as StringName):
			ids.append(companion_id)
	return ids


## Gancho: o diálogo que abre ao falar com um companheiro. Vazio: nenhum.
func _companion_dialogue(_companion_id: StringName) -> String:
	return ""


func _build_systems() -> void:
	noise = NoiseBus.new()
	add_child(noise)
	var rings := NoiseRings.new()
	rings.listen_to(noise)
	add_child(rings)
	navigator = Navigator.new()
	navigator.area_m = Rect2(Vector2.ZERO, size_m)
	add_child(navigator)
	# Os itens do chão ficam embaixo de quem anda.
	items = ItemField.new()
	add_child(items)
	enemies = EnemyField.new()
	enemies.navigator = navigator
	enemies.listen_to(noise)
	add_child(enemies)
	player = PLAYER_SCENE.instantiate() as Player
	player.position = _start_position_m() * GameConfig.PX_PER_M
	player.enemy_field = enemies
	add_child(player)
	enemies.add_target(player)
	party = Party.new()
	party.leader = player
	party.enemy_field = enemies
	party.navigator = navigator
	add_child(party)
	items.party = party
	director = SaveDirector.new()
	director.player = player
	director.party = party
	director.area_m = Rect2(Vector2.ZERO, size_m)
	director.place_name = place_name
	director.level_id = place_id
	add_child(director)
	_build_interface()


func _build_interface() -> void:
	var prompt := InteractionPrompt.new()
	prompt.player = player
	add_child(prompt)
	camera = FollowCamera.new()
	camera.target = player
	add_child(camera)
	director.camera = camera
	hud = GameHud.new()
	hud.player = player
	hud.enemy_field = enemies
	hud.party = party
	add_child(hud)
	hud.pin_objective(Places.is_prologue(place_id))
	var debug_hud := DebugHud.new()
	debug_hud.player = player
	debug_hud.enemy_field = enemies
	debug_hud.party = party
	add_child(debug_hud)
	dialogue_box = DialogueBox.new()
	add_child(dialogue_box)
	conversations = ConversationQueue.new()
	conversations.box = dialogue_box
	add_child(conversations)
	menus = GameMenus.new()
	menus.player = player
	menus.party = party
	menus.item_field = items
	menus.save_director = director
	menus.character.map_source = place_map
	add_child(menus)
	cutscene = Cutscene.new()
	cutscene.player = player
	add_child(cutscene)
	menus.objective_peek_requested.connect(hud.peek_objective)
	menus.main_menu_requested.connect(_on_main_menu_requested)
	dialogue_box.opened.connect(_on_dialogue_opened)
	dialogue_box.closed.connect(_on_dialogue_closed)
	conversations.finished.connect(dialogue_finished.emit)
	enemies.enemy_died.connect(_on_enemy_died)
	player.attack_struck.connect(_on_attack_struck)
	player.hurt.connect(_on_player_hurt)
	player.attack_refused.connect(_on_attack_refused)
	player.noise_made.connect(noise.emit_noise)
	player.steps_made.connect(noise.emit_steps)
	director.restart_requested.connect(_on_restart_requested)
	director.main_menu_requested.connect(_on_main_menu_requested)


# Liga cada peça do cenário ao sistema dela. O(n) nos nós da cena, uma vez.
func _wire(root: Node) -> void:
	for child: Node in root.get_children():
		_wire_piece(child)
		_wire(child)


func _wire_piece(node: Node) -> void:
	if node is RestPoint:
		var point := node as RestPoint
		director.add_rest_point(point)
		_rest_points.append(point)
		point.interacted.connect(func(_by: Player) -> void: menus.open_rest(point))
	elif node is CraftStation:
		var station := node as CraftStation
		station.interacted.connect(func(_by: Player) -> void: menus.open_crafting(station))
	elif node is Workbench:
		(node as Workbench).interacted.connect(func(_by: Player) -> void: menus.open_socket())
	elif node is SupplyCache:
		var cache := node as SupplyCache
		cache.item_field = items
		cache.storage_requested.connect(_on_storage_requested)
		cache.remarked.connect(_on_remarked)
	elif node is WaterTap:
		(node as WaterTap).party = party
		(node as WaterTap).remarked.connect(_on_remarked)
	elif node is Exit:
		(node as Exit).travel_requested.connect(_on_travel_requested)
		(node as Exit).remarked.connect(_on_remarked)
	elif node is FallingDebris:
		var debris := node as FallingDebris
		debris.player = player
		debris.landed.connect(_on_debris_landed)
	elif node is EntryPoint:
		director.add_entry(node as EntryPoint)
	elif node is PointOfInterest:
		(node as PointOfInterest).party = party
		(node as PointOfInterest).remarked.connect(_on_remarked)
	elif node is NoiseSource:
		(node as NoiseSource).bus = noise
	elif node is Npc:
		var npc := node as Npc
		npc.talked.connect(func(_by: Player) -> void: _on_npc_talked_base(npc))
		npc.remarked.connect(_on_remarked)
	elif node is PushableFurniture:
		(node as PushableFurniture).helpers_near = party.standing_near
		_furniture.append(node as PushableFurniture)
	elif node is Barricade:
		_barricades.append(node as Barricade)


# Cada barricada passa a contar todos os móveis pesados do lugar.
func _link_barricades() -> void:
	for barricade: Barricade in _barricades:
		for furniture: PushableFurniture in _furniture:
			barricade.watch(furniture)


# Quem vem de um save (carregar ou trocar de lugar) traz o grupo dele; numa partida nova,
# vale a história.
func _build_party() -> void:
	var ids := _party_ids()
	var pending := Session.peek_pending()
	if pending != null:
		ids.clear()
		for record: Dictionary in pending.members:
			var member_id := StringName(record.get("id", "") as String)
			if COMPANION_PATHS.has(member_id) and not ids.has(member_id):
				ids.append(member_id)
	for index: int in ids.size():
		_add_companion(ids[index], index)


func _add_companion(companion_id: StringName, index: int) -> Companion:
	var path := COMPANION_PATHS.get(companion_id, "") as String
	var data := load(path) as CompanionData if not path.is_empty() else null
	if data == null:
		GameLog.error("lugar", "Companheiro desconhecido: '%s'." % companion_id)
		return null
	var offset := COMPANION_OFFSETS[index % COMPANION_OFFSETS.size()]
	var companion := party.add_companion(data, player.position_m() + offset)
	if companion != null:
		companion.talk_requested.connect(_on_talk_requested.bind(companion_id))
		companion.talk_available = func() -> bool: return _has_companion_dialogue(companion_id)
		companion.refresh_talk()
	return companion


func _start_position_m() -> Vector2:
	for child: Node in find_children("*", "EntryPoint", true, false):
		var entry := child as EntryPoint
		if entry.entry_id == EntryPoint.START:
			return entry.position_m()
	return size_m * 0.5


func _display_name() -> String:
	return place_name if not place_name.is_empty() else String(place_id)


func _dialogue(dialogue_name: String) -> DialogueScript:
	if not _dialogues.has(dialogue_name):
		var problems := PackedStringArray()
		var loaded := DialogueLoader.load_named(dialogue_name, problems)
		if loaded == null:
			GameLog.error(
				"lugar", "Diálogo '%s' recusado: %s." % [dialogue_name, "; ".join(problems)]
			)
		_dialogues[dialogue_name] = loaded
	return _dialogues[dialogue_name] as DialogueScript


# Um arquivo de dados ausente ou trocado não derruba o lugar: vale o infectado padrão, e o
# problema fica registrado.
func _load_infected(path: String) -> InfectedData:
	var data := load(path) as InfectedData
	if data == null:
		GameLog.error("lugar", "Não foi possível ler os dados de infectado em %s." % path)
		return InfectedData.new()
	return data


# Uma saída para um lugar que ainda não existe fecha o trecho jogável, em vez de falhar. A
# troca espera a conversa em curso (o comentário de quem sai pela porta) terminar.
func _on_travel_requested(place: StringName, entry: StringName) -> void:
	while conversations.is_busy():
		await conversations.idle
	if Places.has(place):
		go_to(place, entry)
	else:
		end_of_stretch(String(place))


func _on_debris_landed(_hit_player: bool) -> void:
	camera.shake(DEBRIS_SHAKE)


# Quem conversa com alguém (uma pessoa com diálogo, não só um comentário) passa a conhecê-lo
# (aba Diário, RF13); depois, o gancho do lugar.
func _on_npc_talked_base(npc: Npc) -> void:
	var named := not String(npc.npc_id).is_empty() and not npc.display_name.is_empty()
	if named and not npc.dialogue.is_empty():
		Story.state.meet(npc.npc_id, npc.display_name)
	_on_npc_talked(npc)


# Os pedaços de chão, as paredes e os nomes da cena, em metros. O(n) nos nós.
func _draw_on_map(root: Node, map: PlaceMap) -> void:
	for child: Node in root.get_children():
		if child is Ground:
			var ground := child as Ground
			var corner := ground.global_position / GameConfig.PX_PER_M
			map.add_area(Rect2(corner, ground.size_m), Ground.COLORS.get(ground.look) as Color)
		elif child is Block:
			var block := child as Block
			var center := block.global_position / GameConfig.PX_PER_M
			var rect := Rect2(center - block.size_m / 2.0, block.size_m)
			map.add_wall(rect, Block.COLORS.get(block.look) as Color)
		elif child is WorldLabel:
			var label := child as WorldLabel
			map.add_label(label.text, label.global_position / GameConfig.PX_PER_M)
		if child is Node2D:
			_draw_on_map(child, map)


## Gancho: falar com uma pessoa do cenário. Por padrão, abre o diálogo dela, se tem.
func _on_npc_talked(npc: Npc) -> void:
	if not npc.dialogue.is_empty():
		talk(npc.dialogue)


func _has_companion_dialogue(companion_id: StringName) -> bool:
	return not _companion_dialogue(companion_id).is_empty()


func _on_talk_requested(_by: Player, companion_id: StringName) -> void:
	var dialogue_name := _companion_dialogue(companion_id)
	if not dialogue_name.is_empty():
		talk(dialogue_name)


# A câmera se aproxima um pouco durante a conversa (MV11), e a dica fixa some da tela
# enquanto isso (ela fica embaixo, atrás da caixa); a dica continua valendo.
func _on_dialogue_opened(_dialogue_id: StringName) -> void:
	camera.set_dialogue_focus(true)
	hud.hint().modulate.a = 0.0


func _on_dialogue_closed(_dialogue_id: StringName) -> void:
	camera.set_dialogue_focus(false)
	hud.hint().modulate.a = 1.0


# A tela do armazém abre depois do comentário de quem o abriu: um menu não abre por cima
# de uma conversa.
func _on_storage_requested(cache: SupplyCache) -> void:
	while conversations.is_busy():
		await conversations.idle
	if is_instance_valid(cache):
		menus.open_storage(cache)


# O comentário de uma peça do cenário (um objeto examinado, uma porta trancada, um armazém
# vazio) vira conversa, como qualquer fala.
func _on_remarked(lines: Array[DialogueLine]) -> void:
	say(lines, &"comentario")


# O tremor da câmera faz parte do retorno visual de cada golpe certeiro (CB06).
func _on_attack_struck(_hit: HitInfo, hits: int, charged: bool) -> void:
	if hits == 0:
		return
	camera.shake(player.combat.charged_shake if charged else player.combat.light_shake)


func _on_player_hurt(_damage: float) -> void:
	camera.shake(player.combat.hurt_shake)


# Apertar o ataque sem o pé de cabra, fora de um lugar de paz: ele lembra que está de mão
# vazia, uma vez em cada lugar (a conversa para o jogo; repetir a cada aperto só
# atrapalharia). Quem desliga o ataque por outro motivo (a Dona Zélia, na cena 7) responde
# por conta própria.
func _on_attack_refused() -> void:
	if peaceful or player.armed or not cutscene.has_control() or _refusal_said:
		return
	var text := _empty_hands_line()
	if not text.is_empty():
		_refusal_said = true
		say([you(text)])


# Antes da mancha despertar, ele é uma pessoa comum: sem aba Evolução, sem bancada nem
# redistribuição no descanso, e sem arranhões sorteados nas lutas (a única ferida de
# infectado que conta no prólogo é a do Caio, no beco, e o medo de virar é a história dela).
func _apply_awakening(awake: bool) -> void:
	menus.character.evolution_unlocked = awake
	menus.rest.rpg_unlocked = awake
	enemies.injury_scale = 1.0 if awake else 0.0


# A abertura a frio: sem HUD, sem menus e sem botões, do começo ao fim.
func _hold_still() -> void:
	hud.visible = false
	menus.process_mode = Node.PROCESS_MODE_DISABLED
	cutscene.set_control(false)


# Um infectado derrotado dá experiência e pode deixar um fragmento no chão (RF09, CR01),
# mas só depois que a mancha despertou: antes, o protagonista não sente o pó.
func _on_enemy_died(infected: Infected) -> void:
	if not is_awake():
		return
	# Toda morte de infectado conta para o protagonista, não importa quem bateu (RF09).
	player.gain_experience(infected.data.experience)
	var fragment := FragmentDrop.from_infected(infected.data, _drop_rng)
	if fragment != null:
		# A morte acontece no meio do passo de física de quem bateu: o item entra depois.
		items.place.call_deferred(fragment.item(), 1, infected.position_m())


func _on_main_menu_requested() -> void:
	var error := get_tree().change_scene_to_file(ScenePaths.MAIN_MENU)
	if error != OK:
		GameLog.error("lugar", "Não foi possível voltar ao menu principal (erro %d)." % error)


# A morte volta ao último salvamento: o save já está pendente na `Session`, e o lugar dele
# pode ser outro. Sem save (cena aberta direto), o lugar recomeça do zero.
func _on_restart_requested() -> void:
	var error := OK
	if Session.peek_pending() != null:
		error = get_tree().change_scene_to_file(Session.scene_to_open())
	else:
		error = get_tree().reload_current_scene()
	if error != OK:
		GameLog.error("lugar", "Não foi possível recomeçar (erro %d)." % error)
