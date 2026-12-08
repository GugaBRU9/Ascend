class_name FlowCase
extends TestCase
## Base dos testes de fluxo: montam um pedaço de mundo, simulam a entrada do jogador e
## deixam a física da engine andar, para conferir o comportamento de ponta a ponta.
##
## Cada teste começa com um mundo vazio (`world`) e termina com tudo liberado e todas as
## ações soltas. As medidas dos ajudantes são em metros.
##
## O código do teste sempre roda entre dois passos de física, que é quando a engine entrega
## a entrada de verdade. Assim, `press(ação)` seguido de `frames(1)` equivale a um passo de
## física em que a ação acabou de ser apertada.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const CAIO_PATH: String = "res://data/companions/caio.tres"
const LIA_PATH: String = "res://data/companions/lia.tres"
## Ações de menu da engine que os testes de diálogo e de menus apertam.
const UI_ACTIONS: Array[StringName] = MenuInput.ENGINE_ACTIONS

var tree: SceneTree
var world: Node2D


## Chamado pelo executor antes de cada teste.
func begin_flow(scene_tree: SceneTree) -> void:
	tree = scene_tree
	world = Node2D.new()
	tree.root.add_child(world)
	# Os saves dos testes ficam numa pasta só deles, vazia a cada teste.
	Session.reset()
	Session.store = TestSaves.store()
	TestSaves.clear()
	# Alinha o teste com o intervalo entre dois passos de física.
	await tree.process_frame


## Chamado pelo executor depois de cada teste.
func end_flow() -> void:
	release_all()
	InputDevice.current = InputDevice.Device.KEYBOARD_MOUSE
	# Um teste que parou no meio de um diálogo ou de um menu não deixa o jogo pausado, nem
	# as opções mudadas, para o seguinte.
	GamePause.reset()
	tree.paused = false
	# Nem em câmera lenta (o surto da cena 10).
	Engine.time_scale = 1.0
	Settings.restore_defaults()
	Story.reset()
	Session.reset()
	TestSaves.clear()
	world.queue_free()
	world = null
	await tree.physics_frame
	await tree.process_frame


## Espera `count` passos de física (1/60 s cada) terminarem.
func frames(count: int) -> void:
	for _frame: int in count:
		await tree.physics_frame
	# `physics_frame` avisa o começo do passo; `process_frame` vem depois que ele acaba.
	await tree.process_frame


func press(action: StringName) -> void:
	Input.action_press(action)


func release(action: StringName) -> void:
	Input.action_release(action)


## Aperta e solta uma ação, como um toque de um quadro.
func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)


func release_all() -> void:
	for action: StringName in InputScheme.build():
		Input.action_release(action)
	for action: StringName in UI_ACTIONS:
		Input.action_release(action)


func spawn_player(position_m: Vector2) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = position_m * GameConfig.PX_PER_M
	world.add_child(player)
	return player


## Cria o campo de infectados da área de teste, já ligado ao protagonista.
func spawn_field(player: Player) -> EnemyField:
	var field := EnemyField.new()
	field.set_seed(1)
	# Sem ferimentos por sorteio: os testes conferem números exatos de vida e de dano.
	field.injury_scale = 0.0
	field.add_target(player)
	player.enemy_field = field
	world.add_child(field)
	return field


## Cria o ponto por onde passam os barulhos da área de teste. O protagonista passa a
## avisar os barulhos dele ali, e o campo de infectados, a ouvir. Os dois são opcionais.
func spawn_bus(player: Player, field: EnemyField) -> NoiseBus:
	var bus := NoiseBus.new()
	world.add_child(bus)
	if player != null:
		player.noise_made.connect(bus.emit_noise)
		player.steps_made.connect(bus.emit_steps)
	if field != null:
		field.listen_to(bus)
	return bus


## Cria o mapa de caminhos da área de teste e o entrega ao campo. O mapa fica pronto dois
## passos de física depois; monte as paredes antes disso.
func spawn_navigator(field: EnemyField, area_m: Rect2) -> Navigator:
	var navigator := Navigator.new()
	navigator.area_m = area_m
	world.add_child(navigator)
	field.navigator = navigator
	return navigator


## Cria o grupo do protagonista, sem ninguém. O campo de infectados e o mapa de caminhos
## são opcionais.
func spawn_party(player: Player, field: EnemyField = null, navigator: Navigator = null) -> Party:
	var party := Party.new()
	party.leader = player
	party.enemy_field = field
	party.navigator = navigator
	world.add_child(party)
	return party


## Os dados de um companheiro do jogo, numa cópia que o teste pode mudar.
func companion_data(path: String) -> CompanionData:
	return (load(path) as CompanionData).duplicate() as CompanionData


## Um golpe de um inimigo, vindo de `origin_m`, que tira `damage` de vida.
func enemy_hit(damage: float, origin_m: Vector2 = Vector2.ZERO) -> HitInfo:
	var hit := HitInfo.new()
	hit.origin = origin_m
	hit.damage = damage
	return hit


## Faz o teste mirar como no controle: a mira segue a direção de movimento e, com o
## analógico solto, fica em `direction`. (Sem janela, não há cursor de mouse para mirar.)
func aim_with_stick(player: Player, direction: Vector2) -> void:
	InputDevice.current = InputDevice.Device.GAMEPAD
	player.aim_direction = direction.normalized()


func add_wall(center_m: Vector2, size_m: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = PhysicsLayers.WORLD | PhysicsLayers.SIGHT
	wall.position = center_m * GameConfig.PX_PER_M
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_m * GameConfig.PX_PER_M
	var collision := CollisionShape2D.new()
	collision.shape = rectangle
	wall.add_child(collision)
	world.add_child(wall)
	return wall


func add_obstacle(
	kind: MovementTuning.Traversal, center_m: Vector2, size_m: Vector2
) -> TraversalObstacle:
	var obstacle := TraversalObstacle.new()
	obstacle.kind = kind
	obstacle.size_m = size_m
	obstacle.position = center_m * GameConfig.PX_PER_M
	world.add_child(obstacle)
	return obstacle


## Posição de um nó, em metros.
func position_m(node: Node2D) -> Vector2:
	return node.global_position / GameConfig.PX_PER_M


## Abre um lugar do jogo no mundo do teste, sem trocar a cena de verdade nas saídas (o
## pedido de troca fica no sinal place_change_requested).
func open_level(scene: PackedScene) -> GameLevel:
	var level := scene.instantiate() as GameLevel
	level.acts_on_travel = false
	world.add_child(level)
	return level


## Avança a conversa aberta até ela fechar, escolhendo a opção `choice` (contada de zero)
## sempre que houver escolhas. Desiste depois de `taps` toques.
func finish_dialogue(level: GameLevel, choice: int = 0, taps: int = 30) -> void:
	for _try: int in taps:
		if not level.dialogue_box.is_open():
			return
		if choice > 0 and not level.dialogue_box.choice_texts().is_empty():
			for _step: int in choice:
				await tap(InputScheme.MOVE_DOWN)
				await frames(1)
		await tap(InputScheme.INTERACT)
		await frames(2)
