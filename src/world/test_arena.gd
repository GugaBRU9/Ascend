extends Node2D
## Sala de testes: um espaço fechado para conferir movimentação, câmera, controles,
## combate, barulho, hordas, companheiros, diálogos, HUD, menus, mochilas, ferimentos,
## crafting, evolução, pontos de descanso e salvamento.
##
## Não faz parte do mundo do jogo, que será montado à mão no editor (RF03.5). Aqui a sala é
## montada por código para ser fácil de mudar durante o ajuste. O chão tem uma grade de
## 1 m para dar para medir distâncias a olho. Quando todos os infectados morrem, uma nova
## leva aparece. Quando o protagonista morre, o `SaveDirector` mostra a tela da morte e a
## sala volta ao último salvamento (CB09); no permadeath, o save é apagado e o jogo volta ao
## menu principal (RF10.1).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const COMMON_INFECTED_PATH: String = "res://data/enemies/infectado_comum.tres"
const INFECTED_DOG_PATH: String = "res://data/enemies/cao_infectado.tres"

## Tamanho da sala, em metros.
const SIZE_M := Vector2(40.0, 24.0)
const WALL_THICKNESS_M: float = 1.0
const LABEL_FONT_SIZE: int = 12
## Onde cada infectado da leva aparece, em metros. Todos longe do centro, onde o
## protagonista começa.
const COMMON_SPAWNS: Array[Vector2] = [Vector2(36.0, 13.0), Vector2(4.0, 20.0), Vector2(5.0, 12.0)]
const DOG_SPAWNS: Array[Vector2] = [Vector2(4.0, 4.0), Vector2(36.0, 21.0)]
## A horda da leva: onde nasce, quantos são e o quanto se espalham, em metros.
const HORDE_CENTER := Vector2(33.0, 5.5)
const HORDE_SIZE: int = 12
const HORDE_SPREAD: float = 3.0
## O carro com alarme, para distrair os infectados (SB03).
const CAR_CENTER := Vector2(20.0, 21.0)
const CAR_SIZE := Vector2(2.2, 1.2)
## Os companheiros da sala: os dados de cada um, onde começa em relação ao protagonista
## (em metros) e o diálogo que abre ao falar com ele.
const COMPANIONS: Array[Dictionary] = [
	{
		"path": "res://data/companions/caio.tres",
		"offset": Vector2(-1.6, 0.8),
		"dialogue": "sala_caio",
	},
	{
		"path": "res://data/companions/lia.tres",
		"offset": Vector2(1.6, 1.0),
		"dialogue": "sala_lia",
	},
]
## Marco da história ligado quando a Lia é levantada; muda o que ela diz depois.
const LIA_ID: StringName = &"lia"
const LIA_REVIVED_FLAG: StringName = &"lia_ja_caiu"
## O quadro de avisos, um ponto de interesse para examinar (RF14.2).
const BOARD_CENTER := Vector2(15.0, 16.5)
const BOARD_SIZE := Vector2(1.6, 0.4)
## Os objetivos da sala, para conferir a linha do objetivo e a seta até ele (UI01 e UI02).
const TALK_DIALOGUE: StringName = &"sala_caio"
## Os itens espalhados no canto da sala, para encher as mochilas (SB06): o item, quantos
## e onde, em metros. `water` é a água de um recipiente que não está cheio.
const SUPPLIES: Array[Dictionary] = [
	{"id": &"curativo", "count": 2, "at": Vector2(30.0, 15.0)},
	{"id": &"gaze", "count": 2, "at": Vector2(31.0, 15.0)},
	{"id": &"atadura", "count": 3, "at": Vector2(32.0, 15.0)},
	{"id": &"soro", "count": 1, "at": Vector2(33.0, 15.0)},
	{"id": &"analgesico", "count": 1, "at": Vector2(34.0, 15.0)},
	{"id": &"pomada_queimadura", "count": 1, "at": Vector2(30.0, 16.0)},
	{"id": &"garrafa_agua", "count": 3, "at": Vector2(31.0, 16.0)},
	{"id": &"barra_cereal", "count": 4, "at": Vector2(32.0, 16.0)},
	{"id": &"panela", "count": 1, "at": Vector2(33.0, 16.0)},
	{"id": &"balde", "count": 1, "at": Vector2(34.0, 16.0), "water": 0},
]
const SUPPLIES_LABEL_AT := Vector2(29.6, 13.9)
## Os pontos de descanso (SB11): Interagir abre o menu com Salvar, Descansar, Bancada,
## Redistribuir pontos e Viajar. Dois, para dar para viajar de um ao outro (SB12).
const REST_POINTS: Array[Dictionary] = [
	{"id": &"fogueira", "name": "Fogueira", "at": Vector2(36.5, 15.5)},
	{"id": &"barraca", "name": "Barraca", "at": Vector2(4.0, 15.5)},
]
const REST_SIZE := Vector2(1.2, 0.8)
const PLACE_NAME: String = "Sala de testes"
## A torneira, para encher os recipientes (SB09).
const TAP_CENTER := Vector2(38.5, 15.5)
const TAP_SIZE := Vector2(0.5, 0.5)
## A cozinha da cena 1, junto à parede de cima (CR11): a geladeira e o armário dão os
## ingredientes, o fogão e o balcão abrem a tela de crafting. Na sala, a geladeira e o
## armário nunca esvaziam e errar não gasta nada (estações de tutorial).
const KITCHEN_CACHES: Array[Dictionary] = [
	{
		"name": "Geladeira",
		"at": Vector2(22.0, 1.4),
		"items": ["ovo", "manteiga", "leite"],
		"counts": [2, 1, 1],
		"comment": "Dois ovos, manteiga e um resto de leite. Dá pra fazer alguma coisa.",
	},
	{
		"name": "Armário",
		"at": Vector2(24.2, 1.4),
		"items": ["pao", "frigideira", "pote_cafe"],
		"counts": [2, 1, 1],
		"comment": "Pão, uma frigideira e o pote de café. Vazio, claro.",
	},
]
const KITCHEN_STATIONS: Array[Dictionary] = [
	{"name": "Fogão", "id": &"fogao", "at": Vector2(26.4, 1.4)},
	{"name": "Balcão", "id": &"balcao", "at": Vector2(28.6, 1.4)},
]
const KITCHEN_SIZE := Vector2(1.2, 0.8)
## O engaste (CR01): a bancada, uma caixa com fragmentos de todos os tipos e uma caixa de
## sucata para desmontar. Na sala, as caixas nunca esvaziam.
const WORKBENCH_CENTER := Vector2(36.5, 19.6)
const SOCKET_CACHES: Array[Dictionary] = [
	{
		"name": "Caixa de fragmentos",
		"at": Vector2(38.5, 19.6),
		"items":
		[
			"frag_fogo_ataque_1",
			"frag_ar_passivo_1",
			"frag_agua_ataque_1",
			"frag_energia_passivo_1",
			"frag_terra_passivo_1",
			"frag_forca_periodico_2",
			"frag_velocidade_dano_1",
			"frag_vigor_passivo_1",
		],
		"counts": [1, 1, 1, 1, 1, 1, 1, 1],
		"comment": "Fragmentos. Dá pra encaixar no pé de cabra.",
	},
	{
		"name": "Sucata",
		"at": Vector2(38.5, 21.8),
		"items": ["isqueiro", "radio_quebrado", "bussola"],
		"counts": [1, 1, 1],
		"comment": "Sucata. Desmontando, sai alguma coisa.",
	},
]
const NEXT_WAVE_DELAY: float = 4.0
## Os marcos da sala, que salvam sozinhos (RF11.2).
const MILESTONE_TALKED: StringName = &"marco_sala_falou_com_caio"
const MILESTONE_ALARM: StringName = &"marco_sala_alarme"
const MILESTONE_WAVE: StringName = &"marco_sala_leva_vencida"

var _player: Player
var _camera: FollowCamera
var _enemies: EnemyField
var _noise: NoiseBus
var _party: Party
var _car: NoiseSource
var _dialogue_box: DialogueBox
var _items: ItemField
var _director: SaveDirector
# Diálogos já lidos, por nome, para cada arquivo ser conferido uma vez só.
var _dialogues: Dictionary = {}
var _common_infected: InfectedData
var _infected_dog: InfectedData
# Sorteio dos fragmentos que os infectados deixam.
var _drop_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	# A sala sempre começa com a história em branco.
	Story.reset()
	_build_walls()
	_build_obstacles()
	_common_infected = _load_infected(COMMON_INFECTED_PATH)
	_infected_dog = _load_infected(INFECTED_DOG_PATH)
	_noise = NoiseBus.new()
	add_child(_noise)
	var rings := NoiseRings.new()
	rings.listen_to(_noise)
	add_child(rings)
	var navigator := Navigator.new()
	navigator.area_m = Rect2(Vector2.ZERO, SIZE_M)
	add_child(navigator)
	_build_car()
	# Os itens do chão ficam embaixo de quem anda pela sala.
	_items = ItemField.new()
	add_child(_items)
	_enemies = EnemyField.new()
	_enemies.navigator = navigator
	_enemies.listen_to(_noise)
	add_child(_enemies)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = SIZE_M * 0.5 * GameConfig.PX_PER_M
	_player.enemy_field = _enemies
	add_child(_player)
	_enemies.add_target(_player)
	_build_party(navigator)
	_build_board()
	_build_supplies()
	_director = SaveDirector.new()
	_director.player = _player
	_director.party = _party
	_director.area_m = Rect2(Vector2.ZERO, SIZE_M)
	_director.place_name = PLACE_NAME
	add_child(_director)
	var prompt := InteractionPrompt.new()
	prompt.player = _player
	add_child(prompt)
	_camera = FollowCamera.new()
	_camera.target = _player
	add_child(_camera)
	_director.camera = _camera
	var hud := GameHud.new()
	hud.player = _player
	hud.enemy_field = _enemies
	hud.party = _party
	add_child(hud)
	var debug_hud := DebugHud.new()
	debug_hud.player = _player
	debug_hud.enemy_field = _enemies
	debug_hud.party = _party
	add_child(debug_hud)
	_dialogue_box = DialogueBox.new()
	add_child(_dialogue_box)
	var menus := GameMenus.new()
	menus.player = _player
	menus.party = _party
	menus.item_field = _items
	menus.save_director = _director
	add_child(menus)
	menus.objective_peek_requested.connect(hud.peek_objective)
	menus.main_menu_requested.connect(_on_main_menu_requested)
	_build_kitchen(menus)
	_build_workbench(menus)
	_build_rest_points(menus)
	_enemies.enemy_died.connect(_on_enemy_died)
	_dialogue_box.opened.connect(_on_dialogue_opened)
	_dialogue_box.closed.connect(_on_dialogue_closed)
	_player.attack_struck.connect(_on_attack_struck)
	_player.hurt.connect(_on_player_hurt)
	_player.noise_made.connect(_noise.emit_noise)
	_enemies.cleared.connect(_on_enemies_cleared)
	_car.activated.connect(_on_car_activated)
	Story.set_objective(Objective.new(&"sala_falar", "Fale com o Caio."))
	_director.restart_requested.connect(_on_restart_requested)
	_director.main_menu_requested.connect(_on_main_menu_requested)
	# Depois de tudo montado: um save carregado troca história, grupo e lugar.
	_director.begin()
	_spawn_wave()
	GameLog.info("arena", "Sala de testes carregada.")


## Chão e grade. Desenhados uma vez: a engine guarda o resultado. O(l), com l o número de
## linhas da grade (66 nesta sala).
func _draw() -> void:
	var size_px := SIZE_M * GameConfig.PX_PER_M
	draw_rect(Rect2(Vector2.ZERO, size_px), Palette.FLOOR)
	for column: int in int(SIZE_M.x) + 1:
		var x := column * GameConfig.PX_PER_M
		draw_line(Vector2(x, 0.0), Vector2(x, size_px.y), Palette.FLOOR_GRID, 1.0)
	for row: int in int(SIZE_M.y) + 1:
		var y := row * GameConfig.PX_PER_M
		draw_line(Vector2(0.0, y), Vector2(size_px.x, y), Palette.FLOOR_GRID, 1.0)


func _spawn_wave() -> void:
	for spawn_m: Vector2 in COMMON_SPAWNS:
		_enemies.spawn(_common_infected, spawn_m)
	for spawn_m: Vector2 in DOG_SPAWNS:
		_enemies.spawn(_infected_dog, spawn_m)
	_enemies.spawn_horde(_common_infected, HORDE_CENTER, HORDE_SIZE, HORDE_SPREAD)
	GameLog.info("arena", "Leva de %d infectados em jogo." % _enemies.alive_count())
	Notices.post("Nova leva: %d infectados" % _enemies.alive_count())


# Um arquivo de dados ausente ou trocado não derruba a sala: vale o infectado padrão, e o
# problema fica registrado.
func _load_infected(path: String) -> InfectedData:
	var data := load(path) as InfectedData
	if data == null:
		GameLog.error("arena", "Não foi possível ler os dados de infectado em %s." % path)
		return InfectedData.new()
	return data


# O tremor da câmera faz parte do retorno visual de cada golpe certeiro (CB06).
func _on_attack_struck(_hit: HitInfo, hits: int, charged: bool) -> void:
	if hits == 0:
		return
	_camera.shake(_player.combat.charged_shake if charged else _player.combat.light_shake)


func _on_player_hurt(_damage: float) -> void:
	_camera.shake(_player.combat.hurt_shake)


func _on_enemies_cleared() -> void:
	Notices.post("Leva vencida")
	if Story.objective != null and Story.objective.id == &"sala_leva":
		Story.reach_milestone(MILESTONE_WAVE)
	# O tempo da próxima leva não anda com o jogo pausado.
	await get_tree().create_timer(NEXT_WAVE_DELAY, false).timeout
	if is_inside_tree() and not _player.is_dead():
		_spawn_wave()


# Falar com um companheiro abre o diálogo dele. Um arquivo com problema não abre nada: os
# problemas ficam registrados.
func _on_talk_requested(_by: Player, dialogue_name: String) -> void:
	if not _dialogues.has(dialogue_name):
		var problems := PackedStringArray()
		var loaded := DialogueLoader.load_named(dialogue_name, problems)
		if loaded == null:
			GameLog.error(
				"arena", "Diálogo '%s' recusado: %s." % [dialogue_name, "; ".join(problems)]
			)
		_dialogues[dialogue_name] = loaded
	var dialogue := _dialogues[dialogue_name] as DialogueScript
	if dialogue != null:
		_dialogue_box.open(dialogue, Story.state)


# A câmera se aproxima um pouco durante a conversa (MV11).
func _on_dialogue_opened(_dialogue_id: StringName) -> void:
	_camera.set_dialogue_focus(true)


func _on_dialogue_closed(dialogue_id: StringName) -> void:
	_camera.set_dialogue_focus(false)
	var talking := Story.objective != null and Story.objective.id == &"sala_falar"
	if dialogue_id == TALK_DIALOGUE and talking:
		Story.set_objective(
			Objective.new(&"sala_alarme", "Ligue o alarme do carro.").at(CAR_CENTER)
		)
		Story.reach_milestone(MILESTONE_TALKED)


func _on_car_activated() -> void:
	if Story.objective != null and Story.objective.id == &"sala_alarme":
		Story.set_objective(Objective.new(&"sala_leva", "Acabe com os infectados da sala."))
		Story.reach_milestone(MILESTONE_ALARM)


func _on_tap_used(_by: Player) -> void:
	var added := RestRule.refill(_party.survivors())
	if added > 0:
		Notices.post("Recipientes cheios: +%d de água" % added)
	else:
		Notices.post("Nenhum recipiente para encher")


func _on_main_menu_requested() -> void:
	var error := get_tree().change_scene_to_file(ScenePaths.MAIN_MENU)
	if error != OK:
		GameLog.error("arena", "Não foi possível voltar ao menu principal (erro %d)." % error)


# A morte volta ao último salvamento: o save já está pendente na `Session`.
func _on_restart_requested() -> void:
	var error := get_tree().reload_current_scene()
	if error != OK:
		GameLog.error("arena", "Não foi possível recomeçar a sala (erro %d)." % error)


func _build_walls() -> void:
	var half_wall := WALL_THICKNESS_M * 0.5
	# Paredes de fora.
	_add_wall(Vector2(SIZE_M.x * 0.5, -half_wall), Vector2(SIZE_M.x + 2.0, WALL_THICKNESS_M))
	_add_wall(
		Vector2(SIZE_M.x * 0.5, SIZE_M.y + half_wall), Vector2(SIZE_M.x + 2.0, WALL_THICKNESS_M)
	)
	_add_wall(Vector2(-half_wall, SIZE_M.y * 0.5), Vector2(WALL_THICKNESS_M, SIZE_M.y))
	_add_wall(Vector2(SIZE_M.x + half_wall, SIZE_M.y * 0.5), Vector2(WALL_THICKNESS_M, SIZE_M.y))
	# Paredes de dentro, para testar deslizar e contornar.
	_add_wall(Vector2(20.0, 18.0), Vector2(6.0, 1.0))
	_add_wall(Vector2(8.0, 5.0), Vector2(1.0, 4.0))
	_add_wall(Vector2(32.0, 19.0), Vector2(1.0, 4.0))


func _build_obstacles() -> void:
	_add_obstacle(
		MovementTuning.Traversal.VAULT,
		Vector2(13.0, 12.0),
		Vector2(0.6, 5.0),
		Palette.OBSTACLE_VAULT,
		"Mureta\ncorra contra ela\npara pular"
	)
	_add_obstacle(
		MovementTuning.Traversal.CRAWL,
		Vector2(20.0, 6.0),
		Vector2(5.0, 0.8),
		Palette.OBSTACLE_CRAWL,
		"Passagem baixa: ande contra ela para passar por baixo"
	)
	_add_obstacle(
		MovementTuning.Traversal.CLIMB,
		Vector2(27.0, 12.0),
		Vector2(0.8, 5.0),
		Palette.OBSTACLE_CLIMB,
		"Borda\nsegure a direção\npara escalar"
	)


# O grupo: Caio e Lia começam ao lado do protagonista.
func _build_party(navigator: Navigator) -> void:
	_party = Party.new()
	_party.leader = _player
	_party.enemy_field = _enemies
	_party.navigator = navigator
	add_child(_party)
	for entry: Dictionary in COMPANIONS:
		var path := entry["path"] as String
		var data := load(path) as CompanionData
		if data == null:
			GameLog.error("arena", "Não foi possível ler os dados de companheiro em %s." % path)
			continue
		var companion := _party.add_companion(
			data, _player.position_m() + (entry["offset"] as Vector2)
		)
		if companion == null:
			continue
		companion.talk_requested.connect(_on_talk_requested.bind(entry["dialogue"] as String))
		if data.id == LIA_ID:
			companion.revived.connect(_on_lia_revived)


func _build_board() -> void:
	var board := PointOfInterest.new()
	board.party = _party
	board.comment = "Um quadro de avisos. Todos os recados são de antes."
	board.companion_id = &"caio"
	board.companion_comment = "Ninguém vai voltar pra buscar esses recados."
	board.position = BOARD_CENTER * GameConfig.PX_PER_M
	board.add_child(_rect_visual(BOARD_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	add_child(board)
	_add_label(
		"Quadro de avisos: chegue perto e aperte Interagir",
		BOARD_CENTER + Vector2(-BOARD_SIZE.x * 0.5, BOARD_SIZE.y * 0.5 + 0.2)
	)


# Itens no chão e a torneira. Um item que o jogo não conhece fica de fora, com o motivo no
# log.
func _build_supplies() -> void:
	_items.party = _party
	for entry: Dictionary in SUPPLIES:
		var item := ItemCatalog.find(entry["id"] as StringName)
		if item == null:
			GameLog.error("arena", "Item desconhecido na sala: %s." % entry["id"])
			continue
		_items.place(item, entry["count"] as int, entry["at"] as Vector2, entry.get("water", -1))
	_add_label("Itens: chegue perto e aperte Interagir", SUPPLIES_LABEL_AT)
	_add_station(TAP_CENTER, TAP_SIZE, "Encher recipientes", 0.0, _on_tap_used)
	_add_label("Torneira", TAP_CENTER + Vector2(-TAP_SIZE.x * 0.5, -TAP_SIZE.y * 0.5 - 0.7))


# A cozinha: a geladeira e o armário põem itens nas mochilas; o fogão e o balcão abrem a
# tela de crafting pelos menus do jogo.
func _build_kitchen(menus: GameMenus) -> void:
	for entry: Dictionary in KITCHEN_CACHES:
		var cache := SupplyCache.new()
		cache.name = entry["name"]
		cache.prompt = "Abrir"
		cache.item_ids = PackedStringArray(entry["items"])
		cache.counts = PackedInt32Array(entry["counts"])
		cache.comment = entry["comment"]
		cache.uses = -1
		cache.item_field = _items
		_add_kitchen_spot(cache, entry["name"], entry["at"])
	for entry: Dictionary in KITCHEN_STATIONS:
		var station := CraftStation.new()
		station.name = entry["name"]
		station.prompt = "Usar o %s" % (entry["name"] as String).to_lower()
		station.station_id = entry["id"]
		station.interacted.connect(func(_by: Player) -> void: menus.open_crafting(station))
		_add_kitchen_spot(station, entry["name"], entry["at"])


# A bancada abre a tela do engaste; as caixas dão fragmentos e sucata.
func _build_workbench(menus: GameMenus) -> void:
	var bench := Interactable.new()
	bench.prompt = "Usar a bancada"
	bench.interacted.connect(func(_by: Player) -> void: menus.open_socket())
	_add_kitchen_spot(bench, "Bancada", WORKBENCH_CENTER)
	for entry: Dictionary in SOCKET_CACHES:
		var cache := SupplyCache.new()
		cache.name = entry["name"]
		cache.prompt = "Abrir"
		cache.item_ids = PackedStringArray(entry["items"])
		cache.counts = PackedInt32Array(entry["counts"])
		cache.comment = entry["comment"]
		cache.uses = -1
		cache.item_field = _items
		_add_kitchen_spot(cache, entry["name"], entry["at"])


# Os pontos de descanso abrem o menu deles (SB11).
func _build_rest_points(menus: GameMenus) -> void:
	for entry: Dictionary in REST_POINTS:
		var point := RestPoint.new()
		point.name = entry["name"]
		point.point_id = entry["id"]
		point.display_name = entry["name"]
		point.position = (entry["at"] as Vector2) * GameConfig.PX_PER_M
		point.add_child(_rect_visual(REST_SIZE, Palette.REST_POINT, Palette.TEXT))
		point.interacted.connect(func(_by: Player) -> void: menus.open_rest(point))
		add_child(point)
		_director.add_rest_point(point)
		_add_label(
			"%s: ponto de descanso" % entry["name"],
			(entry["at"] as Vector2) + Vector2(-REST_SIZE.x * 0.5, REST_SIZE.y * 0.5 + 0.1)
		)


# Um infectado derrotado pode deixar um fragmento no chão (CR01, item 2).
func _on_enemy_died(infected: Infected) -> void:
	# Toda morte de infectado conta para o protagonista, não importa quem bateu (RF09).
	_player.gain_experience(infected.data.experience)
	var fragment := FragmentDrop.from_infected(infected.data, _drop_rng)
	if fragment != null:
		# A morte acontece no meio do passo de física de quem bateu: o item entra depois.
		_items.place.call_deferred(fragment.item(), 1, infected.position_m())


func _add_kitchen_spot(spot: Interactable, title: String, center_m: Vector2) -> void:
	spot.position = center_m * GameConfig.PX_PER_M
	spot.add_child(_rect_visual(KITCHEN_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	add_child(spot)
	_add_label(title, center_m + Vector2(-KITCHEN_SIZE.x * 0.5, KITCHEN_SIZE.y * 0.5 + 0.1))


# Um ponto do cenário com uma interação só.
func _add_station(
	center_m: Vector2, size_m: Vector2, prompt: String, hold_time: float, handler: Callable
) -> void:
	var station := Interactable.new()
	station.prompt = prompt
	station.hold_time = hold_time
	station.position = center_m * GameConfig.PX_PER_M
	station.add_child(_rect_visual(size_m, Palette.INTERACTABLE, Palette.TEXT))
	station.interacted.connect(handler)
	add_child(station)


func _build_car() -> void:
	_car = NoiseSource.new()
	_car.bus = _noise
	_car.position = CAR_CENTER * GameConfig.PX_PER_M
	_car.add_child(_rect_visual(CAR_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	_car.add_child(NoiseSourceVisual.new())
	add_child(_car)
	_add_label(
		"Carro: chegue perto e aperte Interagir\no alarme atrai os infectados",
		CAR_CENTER + Vector2(-CAR_SIZE.x * 0.5, CAR_SIZE.y * 0.5 + 0.2)
	)


func _add_wall(center_m: Vector2, size_m: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = PhysicsLayers.WORLD | PhysicsLayers.SIGHT
	wall.position = center_m * GameConfig.PX_PER_M
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	wall.add_child(collision)
	wall.add_child(_rect_visual(size_m, Palette.WALL, Color(0.0, 0.0, 0.0, 0.0)))
	add_child(wall)


func _add_obstacle(
	kind: MovementTuning.Traversal, center_m: Vector2, size_m: Vector2, color: Color, text: String
) -> void:
	var obstacle := TraversalObstacle.new()
	obstacle.kind = kind
	obstacle.size_m = size_m
	obstacle.position = center_m * GameConfig.PX_PER_M
	obstacle.add_child(_rect_visual(size_m, color, Palette.TEXT))
	add_child(obstacle)
	# O texto identifica o tipo sem depender só da cor (RV03 e RV05).
	var offset_m := Vector2(size_m.x * 0.5 + 0.3, -size_m.y * 0.5)
	if size_m.x > size_m.y:
		offset_m = Vector2(-size_m.x * 0.5, -size_m.y * 0.5 - 0.8)
	_add_label(text, center_m + offset_m)


func _add_label(text: String, position_m: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	label.add_theme_color_override("font_color", Palette.TEXT)
	label.add_theme_color_override("font_outline_color", Palette.TEXT_OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	label.position = position_m * GameConfig.PX_PER_M
	add_child(label)


func _rect_visual(size_m: Vector2, color: Color, outline: Color) -> PlaceholderRect:
	var visual := PlaceholderRect.new()
	visual.size_px = size_m * GameConfig.PX_PER_M
	visual.color = color
	visual.outline = outline
	return visual


# Lido na hora: um save carregado troca o `Story.state` inteiro. Um método, não um lambda:
# um lambda que lê uma constante do próprio script prende o script e vaza na saída.
func _on_lia_revived() -> void:
	Story.state.set_flag(LIA_REVIVED_FLAG)
