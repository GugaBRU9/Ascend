extends Node
## Demonstração roteirizada do menu principal e da sala de testes, com capturas de tela.
##
## Não é um teste automático: serve para conferir a aparência a olho (CA02). Ela joga a
## sala de testes com entrada simulada e salva uma imagem em cada momento importante.
##
## Uso: `godot --path . --fixed-fps 60 res://tests/visual/visual_check.tscn -- --out=PASTA`
## Sem `--out`, as imagens vão para `user://capturas`. Precisa de janela (não roda com
## `--headless`, que não desenha nada).

const ARENA_SCENE: PackedScene = preload("res://src/world/test_arena.tscn")
const MAIN_MENU_SCENE: PackedScene = preload("res://src/menus/main_menu.tscn")
## Os lugares das cenas 1 e 2 do prólogo, capturados depois da sala.
const APARTMENT_SCENE: PackedScene = preload("res://src/places/apartamento.tscn")
const BUILDING_SCENE: PackedScene = preload("res://src/places/predio.tscn")
const STREET_SCENE: PackedScene = preload("res://src/places/rua_de_casa.tscn")
const INSTITUTE_SCENE: PackedScene = preload("res://src/places/instituto.tscn")
const EXAM_SCENE: PackedScene = preload("res://src/places/sala_de_prova.tscn")
const COLLAPSE_SCENE: PackedScene = preload("res://src/places/instituto_queda.tscn")
const PARKING_SCENE: PackedScene = preload("res://src/places/estacionamento.tscn")
## Quadros até a abertura da cena 4 terminar e até o resgate acabar, com folga.
const COLLAPSE_OPENING: int = 440
const RESCUE_TIME: int = 400
const CRAWL_SPOT := Vector2(21.0, 12.2)
const PARKING_OPENING: int = 260
## Quadros até a abertura de cada lugar terminar, com folga.
const APARTMENT_OPENING: int = 280
const BUILDING_OPENING: int = 170
## Quadros entre chegar ao ponto e o ônibus parar, com folga.
const BUS_ARRIVAL: int = 360
const BUS_STOP_SPOT := Vector2(22.0, 3.2)
const KITCHEN_VIEW_SPOT := Vector2(13.5, 3.0)
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"
const DOG_PATH: String = "res://data/enemies/cao_infectado.tres"
const OUT_PREFIX: String = "--out="
const DEFAULT_OUT_DIR: String = "user://capturas"
const THUMBNAIL_SIZE := Vector2i(640, 360)
const THUMBNAIL_QUALITY: float = 0.6
## Limite de espera, em passos de física, por um acontecimento do roteiro.
const WAIT_LIMIT: int = 400
## Passos até o HUD sumir depois do último perigo: 7 s cobrem a vida (3 s), o objetivo
## (4 s) e os avisos (3 s).
const CLEAN_SCREEN_WAIT: int = 420
## Espera mais longa, para a horda atravessar a sala até o alarme.
const HORDE_WAIT_LIMIT: int = 720
## A horda do roteiro: onde nasce, quantos são e o quanto se espalham, em metros.
const HORDE_CENTER := Vector2(33.0, 5.5)
const HORDE_SIZE: int = 12
const HORDE_SPREAD: float = 3.0
## Onde fica o carro com alarme da sala de testes, em metros.
const CAR_CENTER := Vector2(20.0, 21.0)
## Onde o protagonista começa e onde fica o quadro de avisos da sala, em metros.
const ROOM_CENTER := Vector2(20.0, 12.0)
const BOARD_CENTER := Vector2(15.0, 16.5)
## Onde nasce o infectado da cena do alerta de ameaça: dentro da sala, fora da tela.
const THREAT_SPOT := Vector2(38.0, 12.0)
## Os itens da sala de testes: o corredor até eles, o primeiro item, a fogueira (ponto de
## descanso) e a torneira, em metros.
const SUPPLIES_PATH := Vector2(24.0, 15.5)
const REST_SPOT := Vector2(36.2, 16.4)
const TAP_SPOT := Vector2(37.9, 15.5)
## A cozinha da sala, junto à parede de cima: onde o protagonista fica diante da
## geladeira, do armário, do fogão e do balcão, em metros.
const FRIDGE_SPOT := Vector2(22.0, 2.6)
const CUPBOARD_SPOT := Vector2(24.2, 2.6)
const STOVE_SPOT := Vector2(26.4, 2.6)
const COUNTER_SPOT := Vector2(28.6, 2.6)
## O engaste: onde o protagonista fica diante da caixa de fragmentos e da bancada.
const FRAGMENT_BOX_SPOT := Vector2(38.5, 18.6)
const WORKBENCH_SPOT := Vector2(36.5, 18.6)
## Um ponto livre ao lado da bancada, para as cenas da evolução.
const EVOLUTION_SPOT := Vector2(34.4, 18.6)
## Os saves das capturas, longe dos saves de quem joga.
const SAVES_DIR: String = "user://capturas/saves"
const EXPORTS_DIR: String = "user://capturas/exportados"
## Distância do item em que o roteiro para para pegá-lo, em metros.
const PICKUP_TOLERANCE: float = 0.35
## Um ponto livre da sala, para a cena da luta em grupo.
const FIGHT_SPOT := Vector2(18.0, 9.0)
## Distância do alvo em que o roteiro para de andar, em metros.
const WALK_TOLERANCE: float = 0.9
const WALK_DEADBAND: float = 0.25
const MOVE_ACTIONS: Array[StringName] = [
	InputScheme.MOVE_LEFT, InputScheme.MOVE_RIGHT, InputScheme.MOVE_UP, InputScheme.MOVE_DOWN
]
## Quantos infectados da horda perto do carro contam como "a horda chegou".
const HORDE_ARRIVED: int = 6
const NEAR_CAR_M: float = 2.5

var _out_dir: String = DEFAULT_OUT_DIR
var _player: Player
var _field: EnemyField
var _camera: FollowCamera
var _car: NoiseSource
var _party: Party
var _dialogue_box: DialogueBox
var _menus: GameMenus
var _items: ItemField
var _debug_hud: DebugHud
var _director: SaveDirector
var _tent: RestPoint
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_PREFIX):
			_out_dir = argument.substr(OUT_PREFIX.length())
	var problem := DirAccess.make_dir_recursive_absolute(_out_dir)
	if problem != OK:
		GameLog.error("capturas", "Falha ao criar a pasta das capturas (erro %d)." % problem)
		get_tree().quit(1)
		return
	# O cursor fica num canto, para não marcar sozinho uma opção de diálogo.
	Input.warp_mouse(Vector2(4.0, 4.0))
	_prepare_saves()
	await _capture_main_menu()
	# Uma partida nova no espaço 1, como pelo menu principal.
	Session.start_new(0, false)
	var arena := ARENA_SCENE.instantiate()
	add_child(arena)
	for child: Node in arena.get_children():
		if child is Player:
			_player = child as Player
		elif child is EnemyField:
			_field = child as EnemyField
		elif child is FollowCamera:
			_camera = child as FollowCamera
		elif child is NoiseSource:
			_car = child as NoiseSource
		elif child is Party:
			_party = child as Party
		elif child is DialogueBox:
			_dialogue_box = child as DialogueBox
		elif child is GameMenus:
			_menus = child as GameMenus
		elif child is ItemField:
			_items = child as ItemField
		elif child is DebugHud:
			_debug_hud = child as DebugHud
		elif child is SaveDirector:
			_director = child as SaveDirector
		elif child is RestPoint and (child as RestPoint).point_id == &"barraca":
			_tent = child as RestPoint
	if _player == null or _field == null:
		GameLog.error("capturas", "A sala de testes não tem protagonista ou campo de infectados.")
		get_tree().quit(1)
		return
	# No roteiro, os ferimentos só aparecem na cena deles, não por sorte.
	_field.injury_scale = 0.0
	await _play()
	await _play_death()
	arena.queue_free()
	await _frames(3)
	await _capture_load_menu()
	await _capture_places()
	GameLog.info("capturas", "Capturas salvas: %d." % _count)
	get_tree().quit(0)


# O menu principal (UI03), antes de a sala existir. Ele só avisa os pedidos, sem trocar de
# cena.
func _capture_main_menu() -> void:
	var menu := MAIN_MENU_SCENE.instantiate() as MainMenu
	menu.acts_on_requests = false
	add_child(menu)
	await _frames(10)
	await _capture("menu_principal")
	menu.queue_free()
	await _frames(2)


# As capturas salvam numa pasta só delas, que começa vazia.
func _prepare_saves() -> void:
	Session.store = SaveStore.new(SAVES_DIR, EXPORTS_DIR)
	for folder_path: String in [SAVES_DIR, EXPORTS_DIR]:
		var folder := DirAccess.open(folder_path)
		if folder == null:
			continue
		for file_name: String in folder.get_files():
			DirAccess.remove_absolute(folder_path.path_join(file_name))


# O menu principal depois de jogar (RF11): Carregar mostra o espaço salvo.
func _capture_load_menu() -> void:
	var menu := MAIN_MENU_SCENE.instantiate() as MainMenu
	menu.acts_on_requests = false
	add_child(menu)
	await _frames(10)
	await _tap(InputScheme.MOVE_DOWN)
	await _frames(2)
	await _tap(InputScheme.MOVE_DOWN)
	await _frames(2)
	await _tap(MenuInput.ACCEPT)
	await _frames(6)
	await _capture("menu_carregar")
	menu.queue_free()
	await _frames(2)


# As cenas 1 e 2 do prólogo: a abertura do apartamento, a cozinha, o corredor com a Dona
# Zélia e a rua com o ônibus no ponto. Cada lugar começa como numa partida nova.
func _capture_places() -> void:
	Session.reset()
	Story.reset()
	var home := APARTMENT_SCENE.instantiate() as GameLevel
	add_child(home)
	await _frames(20)
	await _capture("apartamento_abertura")
	await _frames(APARTMENT_OPENING)
	await _capture("apartamento")
	_move_player(home, KITCHEN_VIEW_SPOT)
	await _frames(20)
	await _capture("apartamento_cozinha")
	home.queue_free()
	await _frames(2)
	Story.reset()
	var hall := BUILDING_SCENE.instantiate() as GameLevel
	add_child(hall)
	await _frames(BUILDING_OPENING)
	await _capture("predio")
	(hall.piece("Zelia") as Npc).talked.emit(hall.player)
	await _frames(10)
	await _capture("predio_zelia")
	for _try: int in 16:
		if not hall.dialogue_box.is_open():
			break
		await _tap(InputScheme.INTERACT)
		await _frames(2)
	hall.queue_free()
	await _frames(2)
	var street := STREET_SCENE.instantiate() as GameLevel
	add_child(street)
	await _frames(20)
	await _capture("rua_de_casa")
	_move_player(street, BUS_STOP_SPOT)
	await _frames(BUS_ARRIVAL)
	await _capture("rua_onibus")
	street.queue_free()
	await _frames(2)
	await _capture_campus()


# As cenas 3 a 5: o Caio na porta do instituto, a sala de prova, o clarão e o desabamento
# (o resgate, o primeiro infectado, os escombros) e o estacionamento de céu amarelo.
func _capture_campus() -> void:
	var institute := INSTITUTE_SCENE.instantiate() as GameLevel
	add_child(institute)
	await _frames(BUILDING_OPENING)
	await _capture("instituto")
	institute.queue_free()
	await _frames(2)
	Story.state.set_flag(&"grupo_caio")
	var exam := EXAM_SCENE.instantiate() as GameLevel
	add_child(exam)
	await _frames(30)
	await _capture("sala_de_prova")
	exam.queue_free()
	await _frames(2)
	var collapse := COLLAPSE_SCENE.instantiate() as GameLevel
	add_child(collapse)
	await _frames(150)
	await _capture("clarao")
	await _frames(COLLAPSE_OPENING - 150)
	await _capture("sala_destruida")
	collapse.call("rescue_now", 1)
	await _frames(RESCUE_TIME)
	await _capture("resgate")
	_move_player(collapse, CRAWL_SPOT)
	await _frames(20)
	await _capture("escombros")
	collapse.queue_free()
	await _frames(2)
	Story.state.set_flag(&"grupo_lia")
	var parking := PARKING_SCENE.instantiate() as GameLevel
	add_child(parking)
	await _frames(PARKING_OPENING)
	await _capture("estacionamento")
	parking.queue_free()
	await _frames(2)


func _move_player(level: GameLevel, at_m: Vector2) -> void:
	level.player.global_position = at_m * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	level.camera.snap()


# A morte (CB09 e RF10): a tela diz que o jogo volta ao último salvamento. O roteiro não
# confirma, para a sala não recomeçar.
func _play_death() -> void:
	_clear_field()
	var knockout := HitInfo.new()
	knockout.damage = 9999.0
	_player.take_hit(knockout)
	await _wait_for(func() -> bool: return _director.death_screen().is_open())
	await _frames(6)
	await _capture("morte")


# O roteiro: o HUD, o grupo, os diálogos e os menus; depois, sozinho, o alerta de ameaça,
# movimento, esquiva, golpe, aviso de ataque, golpe carregado, o cão, o barulho dos passos
# e a horda distraída pelo alarme do carro.
func _play() -> void:
	await _frames(30)
	await _capture("inicio")
	if _debug_hud != null:
		_debug_hud.visible = true
		await _frames(10)
		await _capture("painel_de_testes")
		_debug_hud.visible = false
	# Daqui em diante o roteiro põe em jogo só os infectados de cada cena, para a leva da
	# sala não interferir.
	_clear_field()
	# Sem ninguém atrás do grupo e com a vida cheia, o HUD some sozinho (UI01).
	await _frames(CLEAN_SCREEN_WAIT)
	await _capture("tela_limpa")
	await _play_party()
	await _play_threat()
	# Para a esquerda, onde há espaço livre para a luta que vem depois.
	Input.action_press(InputScheme.MOVE_LEFT)
	await _frames(4)
	await _capture("acelerando")
	await _frames(12)
	await _tap(InputScheme.DODGE)
	await _frames(7)
	await _capture("esquiva")
	Input.action_release(InputScheme.MOVE_LEFT)
	await _frames(40)

	InputDevice.current = InputDevice.Device.GAMEPAD
	_player.aim_direction = Vector2.RIGHT
	# Um infectado comum com mais vida, para aguentar o roteiro inteiro.
	var tough := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	tough.max_health = 200.0
	var infected := _field.spawn(tough, _player.position_m() + Vector2(2.0, 0.0))
	await _frames(2)
	await _tap(InputScheme.ATTACK)
	await _frames(5)
	await _capture("golpe_certeiro")
	await _wait_for(func() -> bool: return infected.brain.windup_ratio() > 0.6)
	await _capture("aviso_do_ataque")
	await _wait_for(func() -> bool: return infected.brain.state == InfectedBrain.State.RECOVER)

	_player.aim_direction = (infected.position_m() - _player.position_m()).normalized()
	Input.action_press(InputScheme.ATTACK)
	await _wait_for(func() -> bool: return _player.charge_ratio() > 0.5)
	await _capture("carregando")
	await _wait_for(func() -> bool: return _player.charge_ratio() >= 1.0)
	_player.aim_direction = (infected.position_m() - _player.position_m()).normalized()
	Input.action_release(InputScheme.ATTACK)
	await _frames(7)
	await _capture("golpe_carregado")
	await _frames(25)
	await _capture("derrubado")

	# Acima do protagonista: o cão nasce virado para baixo e já o vê.
	var dog_data := load(DOG_PATH) as InfectedData
	var dog := _field.spawn(dog_data, _player.position_m() + Vector2(0.0, -2.8))
	await _wait_for(func() -> bool: return dog.brain.windup_ratio() > 0.5)
	await _capture("cao_preparando_o_bote")
	await _wait_for(func() -> bool: return dog.brain.state == InfectedBrain.State.RECOVER)
	await _frames(2)
	await _capture("depois_do_bote")
	await _play_noise()


# Companheiros e diálogos (CP01 a CP05, CB08 e RF14): falar com o Caio e escolher,
# examinar o quadro de avisos, levantar a Lia caída e lutar em grupo. No fim, os
# companheiros saem de cena e o protagonista volta ao centro, para as cenas seguintes
# serem as mesmas de antes.
func _play_party() -> void:
	if _party == null or _dialogue_box == null or _party.members().size() < 2:
		GameLog.warning("capturas", "Sem grupo ou sem caixa de diálogo: as cenas ficaram de fora.")
		return
	var caio := _party.member(&"caio")
	var lia := _party.member(&"lia")
	if caio == null or lia == null:
		GameLog.warning("capturas", "Caio ou Lia não está no grupo: as cenas ficaram de fora.")
		return
	await _walk_to(caio.position_m(), WALK_TOLERANCE)
	await _frames(10)
	await _capture("aviso_de_falar")
	await _tap(InputScheme.INTERACT)
	await _frames(30)
	await _capture("dialogo_primeira_fala")
	await _tap(InputScheme.INTERACT)
	await _frames(2)
	await _tap(InputScheme.INTERACT)
	await _frames(2)
	await _tap(InputScheme.MOVE_DOWN)
	await _frames(4)
	await _capture("dialogo_escolhas")
	await _tap(InputScheme.MOVE_UP)
	await _frames(2)
	await _tap(InputScheme.INTERACT)
	await _frames(4)
	await _capture("dialogo_resposta")
	await _tap(InputScheme.INTERACT)
	await _frames(30)
	await _close_dialogue()
	await _play_menus()
	await _play_supplies(caio)

	await _walk_to(BOARD_CENTER + Vector2(0.0, -1.0), 0.5)
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(20)
	await _capture("comentario_do_protagonista")
	await _frames(100)
	await _capture("comentario_do_companheiro")
	await _close_dialogue()

	await _walk_to(FIGHT_SPOT, WALK_TOLERANCE)
	await _frames(40)
	var knockout := HitInfo.new()
	knockout.damage = 9999.0
	lia.take_hit(knockout)
	await _frames(20)
	await _capture("companheira_caida")
	await _walk_to(lia.position_m(), WALK_TOLERANCE)
	await _frames(8)
	Input.action_press(InputScheme.INTERACT)
	await _wait_for(func() -> bool: return _player.interact_progress() >= 0.5)
	await _capture("levantando_a_companheira")
	await _wait_for(func() -> bool: return not lia.is_downed())
	Input.action_release(InputScheme.INTERACT)
	await _frames(20)
	await _capture("companheira_de_pe")

	# Dois infectados acima do grupo: nascem virados para baixo e já o veem. Batem fraco,
	# para a cena não acabar com o protagonista parado no chão.
	var weak := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	weak.attack_damage = 5.0
	_field.spawn(weak, _player.position_m() + Vector2(-1.5, -5.0))
	_field.spawn(weak, _player.position_m() + Vector2(1.5, -5.0))
	await _wait_for(
		func() -> bool: return caio.brain.windup_ratio() > 0.3 or lia.brain.windup_ratio() > 0.3
	)
	await _capture("grupo_em_luta")
	await _frames(40)
	await _capture("grupo_em_luta_depois")

	await _close_dialogue()
	_clear_field()
	_party.remove_companion(&"caio")
	_party.remove_companion(&"lia")
	_player.global_position = ROOM_CENTER * GameConfig.PX_PER_M
	_player.reset_physics_interpolation()
	_player.health.restore_full()
	await _frames(30)


# HUD e menus (UI01 a UI07): segurar Personagem mostra o objetivo e a seta; depois a
# Pausa, as Opções e o Personagem, cada um aberto e fechado com o botão dele.
func _play_menus() -> void:
	if _menus == null:
		GameLog.warning("capturas", "Sem menus na sala: as cenas ficaram de fora.")
		return
	Input.action_press(InputScheme.CHARACTER)
	await _frames(40)
	await _capture("objetivo_e_seta")
	Input.action_release(InputScheme.CHARACTER)
	await _frames(5)

	await _tap(InputScheme.PAUSE)
	await _frames(3)
	await _capture("menu_de_pausa")
	await _tap_menu(InputScheme.MOVE_DOWN)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("opcoes")
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("opcoes_video")
	await _tap_menu(MenuInput.BACK)
	await _tap_menu(InputScheme.MOVE_DOWN)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("opcoes_controles")
	await _tap(InputScheme.PAUSE)
	await _frames(4)
	await _close_menus()

	await _tap(InputScheme.CHARACTER)
	await _frames(3)
	var cursor := _menus.character.backpack_tab().cursor
	if cursor.backpack != 0 or cursor.slot != 0:
		GameLog.warning(
			"capturas",
			"A marca da Mochila abriu fora do lugar: %d, %d." % [cursor.backpack, cursor.slot]
		)
	await _capture("personagem_mochila")
	await _tap_menu(InputScheme.MENU_TAB_PREVIOUS)
	await _capture("personagem_diario")
	await _tap(InputScheme.CHARACTER)
	await _frames(4)
	await _close_menus()


# Mochilas, ferimentos e descanso (SB04 a SB08, CP06 e UI03): pegar os itens da sala,
# encher o balde, se ferir, tratar e pôr um item no atalho pela aba Mochila, usar o item
# rápido e descansar. No fim, o grupo fica sem ferimentos, para as cenas seguintes.
func _play_supplies(caio: Companion) -> void:
	if _items == null or _menus == null:
		GameLog.warning("capturas", "Sem itens ou sem menus na sala: as cenas ficaram de fora.")
		return
	var pickups: Array[ItemPickup] = []
	for child: Node in _items.get_children():
		if child is ItemPickup:
			pickups.append(child as ItemPickup)
	await _walk_to(SUPPLIES_PATH, WALK_TOLERANCE)
	for index: int in pickups.size():
		await _walk_to(pickups[index].position / GameConfig.PX_PER_M, PICKUP_TOLERANCE)
		await _frames(10)
		if index == 0:
			await _capture("aviso_de_pegar")
		await _tap(InputScheme.INTERACT)
		await _frames(4)
		if index == 2:
			await _capture("itens_pegos")
	await _walk_to(TAP_SPOT, PICKUP_TOLERANCE)
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(10)
	await _capture("torneira")

	_player.survivor.injuries.add(Injury.Kind.CUT)
	_player.survivor.injuries.add(Injury.Kind.STRAINED_BACK)
	caio.survivor.injuries.add(Injury.Kind.SCRATCH)
	var blow := HitInfo.new()
	blow.damage = 45.0
	blow.origin = _player.position_m() + Vector2.RIGHT
	_player.take_hit(blow)
	await _frames(40)
	await _capture("ferimentos_no_hud")

	var tab := _menus.character.backpack_tab()
	await _tap(InputScheme.CHARACTER)
	await _frames(3)
	# O menu abre na última aba usada (UI07), que a cena dos menus deixou no Diário.
	for _try: int in CharacterMenu.Tab.size():
		if _menus.character.current_tab() == CharacterMenu.Tab.BACKPACK:
			break
		await _tap_menu(InputScheme.MENU_TAB_NEXT)
	await _capture("mochila_com_itens")
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("mochila_acoes_do_item")
	tab.action_list().select_id(ItemActions.QUICK)
	await _tap_menu(&"ui_right")
	await _capture("mochila_atalho")
	await _tap_menu(MenuInput.BACK)
	await _tap_menu(InputScheme.MOVE_RIGHT)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("mochila_tratar_corte")
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("mochila_corte_tratado")
	await _tap(InputScheme.CHARACTER)
	await _frames(4)
	await _close_menus()

	await _tap(InputScheme.QUICK_1)
	await _frames(10)
	await _capture("item_rapido")
	await _play_rest_point(caio)

	_player.survivor.injuries.clear()
	caio.survivor.injuries.clear()
	_player.health.restore_full()
	await _play_kitchen()
	await _play_workbench()
	await _play_evolution()
	_player.global_position = SUPPLIES_PATH * GameConfig.PX_PER_M
	await _frames(20)


# O ponto de descanso (SB08, SB11, SB12 e RF11.1): Interagir na fogueira abre o menu;
# Descansar gasta água e comida, devolve a vida e salva; Viajar leva o grupo à barraca. No
# fim, o grupo volta para perto da fogueira.
func _play_rest_point(caio: Companion) -> void:
	# Água e comida para o descanso e para a viagem, de 3 pessoas cada.
	caio.survivor.backpack.add(ItemCatalog.find(&"garrafa_agua"), 6)
	caio.survivor.backpack.add(ItemCatalog.find(&"barra_cereal"), 6)
	if _director != null and _tent != null:
		_director.discover(_tent)
	await _walk_to(REST_SPOT, PICKUP_TOLERANCE)
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(6)
	var rest := _menus.rest
	if not rest.is_open():
		GameLog.warning("capturas", "A fogueira não abriu o menu do ponto de descanso.")
		return
	await _capture("ponto_de_descanso")
	rest.list().select_id(RestMenu.REST)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("descanso")
	rest.list().select_id(RestMenu.TRAVEL)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("viajar")
	await _tap_menu(MenuInput.ACCEPT)
	await _frames(40)
	await _capture("viagem")
	_player.global_position = REST_SPOT * GameConfig.PX_PER_M
	var index := 0
	for companion: Companion in _party.members():
		var spot := REST_SPOT + Vector2(-1.0 + 2.0 * index, 0.8)
		companion.global_position = spot * GameConfig.PX_PER_M
		index += 1
	if _camera != null:
		_camera.snap()
	await _frames(20)


# A cozinha da cena 1 (CR05, CR09 a CR11 e UI03): a geladeira e o armário dão os
# ingredientes; no fogão, ovo com leite vira ovos mexidos e entra no catálogo; no balcão,
# o ovo cru é recusado com uma fala; o Diário mostra o catálogo.
func _play_kitchen() -> void:
	_player.global_position = FRIDGE_SPOT * GameConfig.PX_PER_M
	await _frames(20)
	await _tap(InputScheme.INTERACT)
	await _frames(20)
	await _capture("cozinha_geladeira")
	_player.global_position = CUPBOARD_SPOT * GameConfig.PX_PER_M
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(10)
	_player.global_position = STOVE_SPOT * GameConfig.PX_PER_M
	await _frames(10)
	await _capture("cozinha_aviso_do_fogao")
	await _tap(InputScheme.INTERACT)
	await _frames(4)
	var crafting := _menus.crafting
	if not crafting.is_open():
		GameLog.warning("capturas", "O fogão não abriu a tela de crafting.")
		return
	await _capture("cozinha_fogao")
	for id: StringName in [&"item_ovo", &"item_leite"]:
		crafting.list().select_id(id)
		await _tap_menu(MenuInput.ACCEPT)
	await _capture("cozinha_mistura")
	crafting.list().select_id(CraftingMenu.COMBINE)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("cozinha_ovos_mexidos")
	await _tap_menu(MenuInput.BACK)
	await _frames(120)
	await _capture("cozinha_descoberta")
	_player.global_position = COUNTER_SPOT * GameConfig.PX_PER_M
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(4)
	for id: StringName in [&"item_ovo", &"item_pao"]:
		crafting.list().select_id(id)
		await _tap_menu(MenuInput.ACCEPT)
	crafting.list().select_id(CraftingMenu.COMBINE)
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("cozinha_ovo_cru")
	await _tap_menu(MenuInput.BACK)
	await _frames(4)
	await _tap(InputScheme.CHARACTER)
	await _frames(3)
	for _try: int in CharacterMenu.Tab.size():
		if _menus.character.current_tab() == CharacterMenu.Tab.JOURNAL:
			break
		await _tap_menu(InputScheme.MENU_TAB_NEXT)
	await _capture("diario_catalogo")
	await _tap(InputScheme.CHARACTER)
	await _frames(4)
	await _close_menus()


# Alerta de ameaça (UI01): um infectado persegue o protagonista de fora da tela, e uma seta
# na borda aponta para ele.
func _play_threat() -> void:
	var common := load(COMMON_PATH) as InfectedData
	var infected := _field.spawn(common, THREAT_SPOT)
	var poke := HitInfo.new()
	poke.damage = 1.0
	poke.origin = _player.position_m()
	infected.take_hit(poke)
	await _frames(9)
	await _capture("alerta_de_ameaca")
	_clear_field()
	await _frames(20)


# Um toque num botão de menu, com dois quadros de folga para a tela mudar.
func _tap_menu(action: StringName) -> void:
	await _tap(action)
	await _frames(2)


# Garante que não ficou nenhum menu aberto: o jogo pausado estragaria as cenas seguintes.
func _close_menus() -> void:
	if not _menus.is_any_open():
		return
	GameLog.warning("capturas", "Um menu ficou aberto fora de hora; o roteiro o fechou.")
	_menus.pause.close_menu()
	_menus.character.close_menu()
	_menus.crafting.close_menu()
	_menus.socket.close_menu()
	await _frames(4)


# Garante que não ficou nenhuma conversa aberta: o jogo pausado estragaria as cenas
# seguintes. Se ficou, avisa e avança até ela fechar.
func _close_dialogue() -> void:
	if not _dialogue_box.is_open():
		return
	GameLog.warning("capturas", "Uma conversa ficou aberta fora de hora; o roteiro a fechou.")
	for _try: int in 12:
		if not _dialogue_box.is_open():
			return
		await _tap(InputScheme.INTERACT)
		await _frames(2)


# O engaste (CR01 a CR06): pegar fragmentos, encaixar Fogo e Ar lado a lado na bancada
# (a combinação vai para o catálogo) e ver a queimadura que se espalha num golpe. No fim,
# o núcleo volta vazio, para as cenas seguintes serem as mesmas de antes.
func _play_workbench() -> void:
	_player.global_position = FRAGMENT_BOX_SPOT * GameConfig.PX_PER_M
	await _frames(15)
	await _tap(InputScheme.INTERACT)
	await _frames(15)
	_player.global_position = WORKBENCH_SPOT * GameConfig.PX_PER_M
	await _frames(15)
	await _tap(InputScheme.INTERACT)
	await _frames(4)
	var socket := _menus.socket
	if not socket.is_open():
		GameLog.warning("capturas", "A bancada não abriu a tela do engaste.")
		return
	await _capture("bancada")
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("bancada_escolha")
	socket.choice_list().select_id(&"frag_fogo_ataque_1")
	await _tap_menu(MenuInput.ACCEPT)
	await _tap_menu(&"ui_down")
	await _tap_menu(MenuInput.ACCEPT)
	socket.choice_list().select_id(&"frag_ar_passivo_1")
	await _tap_menu(MenuInput.ACCEPT)
	await _capture("bancada_combinacao")
	await _tap_menu(MenuInput.BACK)
	# Os avisos de coleta dos fragmentos vêm antes na fila: espera a vez da descoberta.
	await _frames(150)
	await _capture("bancada_descoberta")
	await _close_menus()
	var common := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	common.max_health = 200.0
	common.vision_range = 0.01
	common.sense_radius = 0.0
	var target := _field.spawn(common, _player.position_m() + Vector2(0.0, 1.8))
	_field.spawn(common, _player.position_m() + Vector2(1.6, 2.8))
	InputDevice.current = InputDevice.Device.GAMEPAD
	_player.aim_direction = Vector2.DOWN
	await _frames(2)
	await _tap(InputScheme.ATTACK)
	await _frames(20)
	await _capture("chamas_que_se_espalham")
	InputDevice.current = InputDevice.Device.KEYBOARD_MOUSE
	if target.ailments.is_burning():
		GameLog.info("capturas", "O golpe com Fogo queimou o alvo.")
	_clear_field()
	var core := _player.survivor.weapon_core
	for slot: int in core.slot_count():
		core.remove(slot)
	await _frames(10)


# A evolução (RF09, RF12 e CB07): experiência sobe o nível; aberta como pelo ponto de
# descanso, a aba Evolução investe e redistribui; Q e F usam a Labareda e o Tremor, que
# aparecem no HUD. No fim a evolução volta ao começo, para não mudar as cenas seguintes.
func _play_evolution() -> void:
	_player.global_position = EVOLUTION_SPOT * GameConfig.PX_PER_M
	await _frames(15)
	_player.gain_experience(73)
	await _frames(20)
	await _capture("nivel_novo")
	_menus.open_respec()
	await _frames(4)
	var character := _menus.character
	if not character.is_open():
		GameLog.warning("capturas", "A redistribuição não abriu a aba Evolução.")
		return
	var tab := character.evolution_tab()
	await _capture("evolucao")
	tab.list().select_id(&"tipo_fogo")
	await _tap_menu(MenuInput.ACCEPT)
	for _point: int in 3:
		await _tap_menu(MenuInput.ACCEPT)
	await _capture("evolucao_investir")
	await _tap_menu(MenuInput.BACK)
	for _point: int in 3:
		_player.evolution.invest(EvolutionType.Kind.EARTH)
	_player.evolution.equip(1, &"tremor")
	tab.list().select_id(&"hab_labareda")
	await _tap_menu(MenuInput.ACCEPT)
	await _tap_menu(MenuInput.ACCEPT)
	await _tap_menu(MenuInput.BACK)
	await _capture("evolucao_habilidades")
	await _tap_menu(MenuInput.BACK)
	await _frames(4)
	await _close_menus()
	_player.global_position = FIGHT_SPOT * GameConfig.PX_PER_M
	var common := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	common.max_health = 200.0
	common.vision_range = 0.01
	common.sense_radius = 0.0
	for offset: Vector2 in [Vector2(2.2, 0.0), Vector2(2.6, 0.9), Vector2(2.4, -0.9)]:
		_field.spawn(common, FIGHT_SPOT + offset)
	_field.spawn(common, FIGHT_SPOT + Vector2(-2.2, 0.0))
	InputDevice.current = InputDevice.Device.GAMEPAD
	_player.aim_direction = Vector2.RIGHT
	await _frames(10)
	await _tap(InputScheme.ABILITY_1)
	await _frames(4)
	await _capture("labareda")
	await _frames(30)
	await _tap(InputScheme.ABILITY_2)
	await _frames(4)
	await _capture("tremor")
	InputDevice.current = InputDevice.Device.KEYBOARD_MOUSE
	_clear_field()
	_player.set_evolution(EvolutionState.new())
	await _frames(10)


# Anda até um ponto da sala, em linha reta, apertando as direções. Para a `tolerance_m`
# do ponto, ou no limite de espera.
func _walk_to(point_m: Vector2, tolerance_m: float) -> void:
	for _frame: int in WAIT_LIMIT:
		var offset := point_m - _player.position_m()
		if offset.length() <= tolerance_m:
			break
		_hold(InputScheme.MOVE_LEFT, offset.x < -WALK_DEADBAND)
		_hold(InputScheme.MOVE_RIGHT, offset.x > WALK_DEADBAND)
		_hold(InputScheme.MOVE_UP, offset.y < -WALK_DEADBAND)
		_hold(InputScheme.MOVE_DOWN, offset.y > WALK_DEADBAND)
		await _frames(1)
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)


func _hold(action: StringName, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


# Barulho (SB01 a SB03): os passos abrem anéis, o alarme do carro chama a horda, e o
# protagonista se afasta agachado, em silêncio.
func _play_noise() -> void:
	_clear_field()
	var common := load(COMMON_PATH) as InfectedData
	_field.spawn_horde(common, HORDE_CENTER, HORDE_SIZE, HORDE_SPREAD)
	Input.action_press(InputScheme.MOVE_DOWN)
	await _frames(30)
	await _capture("passos_fazem_barulho")
	await _wait_for(func() -> bool: return _player.position_m().y >= CAR_CENTER.y)
	Input.action_release(InputScheme.MOVE_DOWN)
	Input.action_press(InputScheme.MOVE_RIGHT)
	await _wait_for(func() -> bool: return _player.position_m().x >= CAR_CENTER.x - 1.5)
	Input.action_release(InputScheme.MOVE_RIGHT)
	await _frames(10)
	await _tap(InputScheme.INTERACT)
	await _frames(5)
	await _capture("alarme_do_carro")
	# Longe o bastante para a horda, ao chegar no carro, não ver o protagonista.
	Input.action_press(InputScheme.MOVE_LEFT)
	await _frames(140)
	Input.action_release(InputScheme.MOVE_LEFT)
	await _tap(InputScheme.CROUCH)
	await _wait_for(func() -> bool: return _horde_near_car() >= HORDE_ARRIVED, HORDE_WAIT_LIMIT)
	await _capture("escondido_em_silencio")
	if _camera == null or _car == null:
		GameLog.warning("capturas", "Sem câmera ou sem carro: a cena da horda ficou de fora.")
		return
	# O protagonista ficou longe, fora da tela; a câmera vai até o carro para mostrar a
	# horda em volta dele.
	_camera.target = _car
	await _frames(30)
	await _capture("horda_em_volta_do_carro")
	_camera.target = _player


# Tira de jogo todos os infectados da sala.
func _clear_field() -> void:
	for child: Node in _field.get_children():
		var infected := child as Infected
		if infected != null and infected.active:
			_field.release(infected)


func _horde_near_car() -> int:
	var count := 0
	for child: Node in _field.get_children():
		var infected := child as Infected
		if infected == null or not infected.active or infected.horde_id < 0:
			continue
		if infected.position_m().distance_to(CAR_CENTER) <= NEAR_CAR_M:
			count += 1
	return count


func _frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)


# Espera a condição valer, até o limite. Se não valer, o roteiro segue assim mesmo, e a
# captura mostra o que houve.
func _wait_for(condition: Callable, limit: int = WAIT_LIMIT) -> void:
	for _frame: int in limit:
		if condition.call():
			return
		await _frames(1)
	GameLog.warning("capturas", "Um momento do roteiro não aconteceu a tempo.")


# Salva a tela em tamanho cheio (PNG) e uma miniatura (JPG), numeradas na ordem.
func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		GameLog.error("capturas", "Sem imagem para salvar em '%s'." % label)
		return
	_count += 1
	var base := "%s/%02d_%s" % [_out_dir, _count, label]
	var problem := image.save_png(base + ".png")
	if problem != OK:
		GameLog.error("capturas", "Falha ao salvar a captura '%s' (erro %d)." % [label, problem])
		return
	image.resize(THUMBNAIL_SIZE.x, THUMBNAIL_SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.save_jpg(base + ".mini.jpg", THUMBNAIL_QUALITY)
	# A captura termina no meio do desenho do quadro. O roteiro volta a andar no começo
	# do quadro seguinte, que é quando um aperto simulado é visto por quem lê os botões a
	# cada quadro (a caixa de diálogo, que funciona com o jogo pausado).
	await get_tree().process_frame
