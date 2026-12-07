extends GameLevel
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
## Os companheiros da sala e o diálogo que abre ao falar com cada um.
const COMPANION_DIALOGUES: Dictionary = {&"caio": "sala_caio", &"lia": "sala_lia"}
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

var _car: NoiseSource


func _build_layout() -> void:
	# A sala sempre começa com a história em branco; um save carregado a troca depois.
	Story.reset()
	place_id = Places.TEST_ROOM
	place_name = PLACE_NAME
	size_m = SIZE_M
	_build_walls()
	_build_obstacles()
	_build_car()
	_build_board()
	_build_tap()
	_build_kitchen()
	_build_workbench()
	_build_rest_points()


func _party_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(COMPANION_DIALOGUES.keys())
	return ids


func _companion_dialogue(companion_id: StringName) -> String:
	return COMPANION_DIALOGUES.get(companion_id, "") as String


func _setup() -> void:
	_place_supplies()
	var lia := party.member(LIA_ID)
	if lia != null:
		lia.revived.connect(_on_lia_revived)
	enemies.cleared.connect(_on_enemies_cleared)
	_car.activated.connect(_on_car_activated)
	dialogue_finished.connect(_on_dialogue_finished)
	Story.set_objective(Objective.new(&"sala_falar", "Fale com o Caio."))


func _start() -> void:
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
		enemies.spawn(common_infected, spawn_m)
	for spawn_m: Vector2 in DOG_SPAWNS:
		enemies.spawn(infected_dog, spawn_m)
	enemies.spawn_horde(common_infected, HORDE_CENTER, HORDE_SIZE, HORDE_SPREAD)
	GameLog.info("arena", "Leva de %d infectados em jogo." % enemies.alive_count())
	Notices.post("Nova leva: %d infectados" % enemies.alive_count())


func _on_enemies_cleared() -> void:
	Notices.post("Leva vencida")
	if Story.objective != null and Story.objective.id == &"sala_leva":
		Story.reach_milestone(MILESTONE_WAVE)
	# O tempo da próxima leva não anda com o jogo pausado.
	await get_tree().create_timer(NEXT_WAVE_DELAY, false).timeout
	if is_inside_tree() and not player.is_dead():
		_spawn_wave()


func _on_dialogue_finished(dialogue_id: StringName) -> void:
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


func _build_board() -> void:
	var board := PointOfInterest.new()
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


# Itens no chão. Um item que o jogo não conhece fica de fora, com o motivo no log.
func _place_supplies() -> void:
	for entry: Dictionary in SUPPLIES:
		var item := ItemCatalog.find(entry["id"] as StringName)
		if item == null:
			GameLog.error("arena", "Item desconhecido na sala: %s." % entry["id"])
			continue
		items.place(item, entry["count"] as int, entry["at"] as Vector2, entry.get("water", -1))
	_add_label("Itens: chegue perto e aperte Interagir", SUPPLIES_LABEL_AT)


# A torneira enche os recipientes do grupo e nunca seca.
func _build_tap() -> void:
	var tap := WaterTap.new()
	tap.name = "Torneira"
	tap.position = TAP_CENTER * GameConfig.PX_PER_M
	tap.add_child(_rect_visual(TAP_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	add_child(tap)
	_add_label("Torneira", TAP_CENTER + Vector2(-TAP_SIZE.x * 0.5, -TAP_SIZE.y * 0.5 - 0.7))


# A cozinha: a geladeira e o armário põem itens nas mochilas; o fogão e o balcão abrem a
# tela de crafting pelos menus do jogo.
func _build_kitchen() -> void:
	for entry: Dictionary in KITCHEN_CACHES:
		var cache := SupplyCache.new()
		cache.name = entry["name"]
		cache.prompt = "Abrir"
		cache.item_ids = PackedStringArray(entry["items"])
		cache.counts = PackedInt32Array(entry["counts"])
		cache.comment = entry["comment"]
		cache.uses = -1
		_add_kitchen_spot(cache, entry["name"], entry["at"])
	for entry: Dictionary in KITCHEN_STATIONS:
		var station := CraftStation.new()
		station.name = entry["name"]
		station.prompt = "Usar o %s" % (entry["name"] as String).to_lower()
		station.station_id = entry["id"]
		_add_kitchen_spot(station, entry["name"], entry["at"])


# A bancada abre a tela do engaste; as caixas dão fragmentos e sucata.
func _build_workbench() -> void:
	var bench := Workbench.new()
	_add_kitchen_spot(bench, "Bancada", WORKBENCH_CENTER)
	for entry: Dictionary in SOCKET_CACHES:
		var cache := SupplyCache.new()
		cache.name = entry["name"]
		cache.prompt = "Abrir"
		cache.item_ids = PackedStringArray(entry["items"])
		cache.counts = PackedInt32Array(entry["counts"])
		cache.comment = entry["comment"]
		cache.uses = -1
		_add_kitchen_spot(cache, entry["name"], entry["at"])


# Os pontos de descanso abrem o menu deles (SB11).
func _build_rest_points() -> void:
	for entry: Dictionary in REST_POINTS:
		var point := RestPoint.new()
		point.name = entry["name"]
		point.point_id = entry["id"]
		point.display_name = entry["name"]
		point.position = (entry["at"] as Vector2) * GameConfig.PX_PER_M
		point.add_child(_rect_visual(REST_SIZE, Palette.REST_POINT, Palette.TEXT))
		add_child(point)
		_add_label(
			"%s: ponto de descanso" % entry["name"],
			(entry["at"] as Vector2) + Vector2(-REST_SIZE.x * 0.5, REST_SIZE.y * 0.5 + 0.1)
		)


func _add_kitchen_spot(spot: Interactable, title: String, center_m: Vector2) -> void:
	spot.position = center_m * GameConfig.PX_PER_M
	spot.add_child(_rect_visual(KITCHEN_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	add_child(spot)
	_add_label(title, center_m + Vector2(-KITCHEN_SIZE.x * 0.5, KITCHEN_SIZE.y * 0.5 + 0.1))


func _build_car() -> void:
	_car = NoiseSource.new()
	_car.position = CAR_CENTER * GameConfig.PX_PER_M
	_car.add_child(_rect_visual(CAR_SIZE, Palette.INTERACTABLE, Palette.TEXT))
	_car.add_child(NoiseSourceVisual.new())
	add_child(_car)
	_add_label(
		"Carro: chegue perto e aperte Interagir\no alarme atrai os infectados",
		CAR_CENTER + Vector2(-CAR_SIZE.x * 0.5, CAR_SIZE.y * 0.5 + 0.2)
	)


func _add_wall(center_m: Vector2, extent_m: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = PhysicsLayers.WORLD | PhysicsLayers.SIGHT
	wall.position = center_m * GameConfig.PX_PER_M
	var rectangle := RectangleShape2D.new()
	rectangle.size = extent_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	wall.add_child(collision)
	wall.add_child(_rect_visual(extent_m, Palette.WALL, Color(0.0, 0.0, 0.0, 0.0)))
	add_child(wall)


func _add_obstacle(
	kind: MovementTuning.Traversal, center_m: Vector2, extent_m: Vector2, color: Color, text: String
) -> void:
	var obstacle := TraversalObstacle.new()
	obstacle.kind = kind
	obstacle.size_m = extent_m
	obstacle.position = center_m * GameConfig.PX_PER_M
	obstacle.add_child(_rect_visual(extent_m, color, Palette.TEXT))
	add_child(obstacle)
	# O texto identifica o tipo sem depender só da cor (RV03 e RV05).
	var offset_m := Vector2(extent_m.x * 0.5 + 0.3, -extent_m.y * 0.5)
	if extent_m.x > extent_m.y:
		offset_m = Vector2(-extent_m.x * 0.5, -extent_m.y * 0.5 - 0.8)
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


func _rect_visual(extent_m: Vector2, color: Color, outline: Color) -> PlaceholderRect:
	var visual := PlaceholderRect.new()
	visual.size_px = extent_m * GameConfig.PX_PER_M
	visual.color = color
	visual.outline = outline
	return visual


# Lido na hora: um save carregado troca o `Story.state` inteiro.
func _on_lia_revived() -> void:
	Story.state.set_flag(LIA_REVIVED_FLAG)
