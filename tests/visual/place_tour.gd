class_name PlaceTour
extends RefCounted
## A parte do roteiro de capturas que passa pelos lugares do prólogo (cenas 1 a 11), um de
## cada vez, como numa partida nova. Fica fora do roteiro da sala de testes para cada
## arquivo ter um assunto só.
##
## Quem chama dá o nó onde os lugares entram e as três ações do roteiro: esperar quadros,
## salvar uma captura e tocar um botão.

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
const AVENUE_SCENE: PackedScene = preload("res://src/places/avenida.tscn")
const BACK_STREETS_SCENE: PackedScene = preload("res://src/places/ruas_de_tras.tscn")
const AFTERNOON_STREET_SCENE: PackedScene = preload("res://src/places/rua_de_casa_tarde.tscn")
const AFTERNOON_HALL_SCENE: PackedScene = preload("res://src/places/predio_tarde.tscn")
const AFTERNOON_HOME_SCENE: PackedScene = preload("res://src/places/apartamento_tarde.tscn")
## A abertura da avenida e a das ruas de trás com a buzina, em quadros, com folga.
const AVENUE_OPENING: int = 250
const BACK_STREETS_OPENING: int = 420
## Quadros até a abertura de cada lugar terminar, com folga.
const APARTMENT_OPENING: int = 280
const BUILDING_OPENING: int = 170
## Quadros entre chegar ao ponto e o ônibus parar, com folga.
const BUS_ARRIVAL: int = 360
const BUS_STOP_SPOT := Vector2(22.0, 3.2)
const KITCHEN_VIEW_SPOT := Vector2(13.5, 3.0)
const MORNING_HALL_SCENE: PackedScene = preload("res://src/places/predio_manha.tscn")
const MORNING_STREET_SCENE: PackedScene = preload("res://src/places/rua_de_casa_manha.tscn")
const PHARMACY_SCENE: PackedScene = preload("res://src/places/farmacia.tscn")
const SIEGE_STREET_SCENE: PackedScene = preload("res://src/places/rua_de_casa_cerco.tscn")
const SIEGE_HOME_SCENE: PackedScene = preload("res://src/places/apartamento_cerco.tscn")
const SURGE_HALL_SCENE: PackedScene = preload("res://src/places/predio_surto.tscn")
const ROOF_SCENE: PackedScene = preload("res://src/places/terraco.tscn")
const NEIGHBORHOOD_SCENE: PackedScene = preload("res://src/places/bairro.tscn")
## A Dona Zélia agarra o braço e o surto começa, com folga.
const SURGE_START: int = 520
## A caminhonete chega e os saqueadores entram, com folga.
const LOOTERS_ARRIVAL: int = 300

var _host: Node
var _frames: Callable
var _capture: Callable
var _tap: Callable


func _init(host: Node, frames: Callable, capture: Callable, tap: Callable) -> void:
	_host = host
	_frames = frames
	_capture = capture
	_tap = tap


# As cenas 1 e 2 do prólogo: a abertura do apartamento, a cozinha, o corredor com a Dona
# Zélia e a rua com o ônibus no ponto. Cada lugar começa como numa partida nova.
func run() -> void:
	Session.reset()
	Story.reset()
	var home := APARTMENT_SCENE.instantiate() as GameLevel
	_host.add_child(home)
	await _frames.call(20)
	await _capture.call("apartamento_abertura")
	await _frames.call(APARTMENT_OPENING)
	await _capture.call("apartamento")
	_move_player(home, KITCHEN_VIEW_SPOT)
	await _frames.call(20)
	await _capture.call("apartamento_cozinha")
	home.queue_free()
	await _frames.call(2)
	Story.reset()
	var hall := BUILDING_SCENE.instantiate() as GameLevel
	_host.add_child(hall)
	await _frames.call(BUILDING_OPENING)
	await _capture.call("predio")
	(hall.piece("Zelia") as Npc).talked.emit(hall.player)
	await _frames.call(10)
	await _capture.call("predio_zelia")
	for _try: int in 16:
		if not hall.dialogue_box.is_open():
			break
		await _tap.call(InputScheme.INTERACT)
		await _frames.call(2)
	hall.queue_free()
	await _frames.call(2)
	var street := STREET_SCENE.instantiate() as GameLevel
	_host.add_child(street)
	await _frames.call(20)
	await _capture.call("rua_de_casa")
	_move_player(street, BUS_STOP_SPOT)
	await _frames.call(BUS_ARRIVAL)
	await _capture.call("rua_onibus")
	street.queue_free()
	await _frames.call(2)
	await _capture_campus()


# As cenas 3 a 5: o Caio na porta do instituto, a sala de prova, o clarão e o desabamento
# (o resgate, o primeiro infectado, os escombros) e o estacionamento de céu amarelo.
func _capture_campus() -> void:
	var institute := INSTITUTE_SCENE.instantiate() as GameLevel
	_host.add_child(institute)
	await _frames.call(BUILDING_OPENING)
	await _capture.call("instituto")
	institute.queue_free()
	await _frames.call(2)
	Story.state.set_flag(&"grupo_caio")
	var exam := EXAM_SCENE.instantiate() as GameLevel
	_host.add_child(exam)
	await _frames.call(30)
	await _capture.call("sala_de_prova")
	exam.queue_free()
	await _frames.call(2)
	var collapse := COLLAPSE_SCENE.instantiate() as GameLevel
	_host.add_child(collapse)
	await _frames.call(150)
	await _capture.call("clarao")
	await _frames.call(COLLAPSE_OPENING - 150)
	await _capture.call("sala_destruida")
	collapse.call("rescue_now", 1)
	await _frames.call(RESCUE_TIME)
	await _capture.call("resgate")
	_move_player(collapse, CRAWL_SPOT)
	await _frames.call(20)
	await _capture.call("escombros")
	collapse.queue_free()
	await _frames.call(2)
	Story.state.set_flag(&"grupo_lia")
	var parking := PARKING_SCENE.instantiate() as GameLevel
	_host.add_child(parking)
	await _frames.call(PARKING_OPENING)
	await _capture.call("estacionamento")
	parking.queue_free()
	await _frames.call(2)
	await _capture_streets()


# As cenas 6 e 7: a rua residencial e a avenida (o ônibus, a mulher de avental), as ruas de
# trás (a buzina, o carro capotado), o Pipoca, a Dona Zélia e a barricada.
func _capture_streets() -> void:
	Story.state.set_flag(&"ficou_com_pe_de_cabra")
	var avenue := AVENUE_SCENE.instantiate() as GameLevel
	_host.add_child(avenue)
	await _frames.call(AVENUE_OPENING)
	await _capture.call("avenida")
	_move_player(avenue, Vector2(66.0, 11.0))
	await _frames.call(20)
	await _capture.call("avenida_onibus")
	Story.state.set_flag(&"marco_onibus")
	_move_player(avenue, Vector2(93.0, 12.0))
	(avenue.piece("Avental") as TriggerZone).entered.emit(avenue.player)
	await _frames.call(25)
	await _capture.call("mulher_de_avental")
	avenue.queue_free()
	await _frames.call(2)
	var back := BACK_STREETS_SCENE.instantiate() as GameLevel
	_host.add_child(back)
	await _frames.call(BACK_STREETS_OPENING)
	await _capture.call("ruas_de_tras")
	_move_player(back, Vector2(36.0, 16.0))
	await _frames.call(20)
	await _capture.call("carro_capotado")
	back.queue_free()
	await _frames.call(2)
	var street := AFTERNOON_STREET_SCENE.instantiate() as GameLevel
	_host.add_child(street)
	await _frames.call(10)
	_move_player(street, Vector2(25.5, 3.0))
	(street.piece("PertoDoPipoca") as TriggerZone).entered.emit(street.player)
	await _frames.call(80)
	await _capture.call("pipoca")
	street.queue_free()
	await _frames.call(2)
	var hall := AFTERNOON_HALL_SCENE.instantiate() as GameLevel
	_host.add_child(hall)
	await _frames.call(10)
	_move_player(hall, Vector2(14.0, 3.0))
	(hall.piece("PertoDaZelia") as TriggerZone).entered.emit(hall.player)
	await _frames.call(90)
	await _capture.call("dona_zelia")
	hall.queue_free()
	await _frames.call(2)
	var home := AFTERNOON_HOME_SCENE.instantiate() as GameLevel
	_host.add_child(home)
	await _frames.call(10)
	var sofa := home.piece("Sofa") as PushableFurniture
	sofa.global_position = Vector2(11.2, 9.95) * GameConfig.PX_PER_M
	sofa.moved.emit()
	_move_player(home, Vector2(14.0, 6.95))
	await _frames.call(20)
	await _capture.call("barricada")
	home.queue_free()
	await _frames.call(2)
	await _capture_first_night()


# As cenas 8 e 9: a noite no apartamento, o corredor e a rua da manhã, a coleta na
# farmácia, os saqueadores e o beco.
func _capture_first_night() -> void:
	for flag: StringName in [&"marco_barricada", &"marco_agua", &"marco_jantar"]:
		Story.state.set_flag(flag)
	Story.state.set_flag(&"conversa_da_noite")
	var night := AFTERNOON_HOME_SCENE.instantiate() as GameLevel
	_host.add_child(night)
	await _frames.call(10)
	_move_player(night, Vector2(8.0, 1.8))
	await _frames.call(20)
	await _capture.call("noite")
	night.queue_free()
	await _frames.call(2)
	for flag: StringName in [&"mancha_no_braco", &"marco_amanhecer"]:
		Story.state.set_flag(flag)
	var hall := MORNING_HALL_SCENE.instantiate() as GameLevel
	_host.add_child(hall)
	await _frames.call(20)
	_move_player(hall, Vector2(9.0, 2.0))
	await _frames.call(20)
	await _capture.call("predio_manha")
	hall.queue_free()
	await _frames.call(2)
	var street := MORNING_STREET_SCENE.instantiate() as GameLevel
	_host.add_child(street)
	await _frames.call(10)
	_move_player(street, Vector2(16.0, 10.8))
	await _frames.call(30)
	await _capture.call("rua_de_casa_manha")
	street.queue_free()
	await _frames.call(2)
	var pharmacy := PHARMACY_SCENE.instantiate() as GameLevel
	_host.add_child(pharmacy)
	await _frames.call(10)
	_move_player(pharmacy, Vector2(12.0, 9.5))
	await _frames.call(20)
	await _capture.call("farmacia")
	pharmacy.call("_engine")
	await _frames.call(LOOTERS_ARRIVAL)
	await _capture.call("saqueadores")
	pharmacy.queue_free()
	await _frames.call(2)
	Story.state.set_flag(&"saqueadores_partiram")
	var alley := PHARMACY_SCENE.instantiate() as GameLevel
	_host.add_child(alley)
	await _frames.call(10)
	_move_player(alley, Vector2(9.0, 20.4))
	var caio := alley.party.member(&"caio")
	if caio != null:
		caio.global_position = Vector2(10.6, 20.0) * GameConfig.PX_PER_M
		caio.reset_physics_interpolation()
	(alley.piece("Beco") as TriggerZone).entered.emit(alley.player)
	await _frames.call(40)
	await _capture.call("beco")
	alley.queue_free()
	await _frames.call(2)
	await _capture_siege()
	await _capture_neighborhood()


# As cenas 10 e 11: contra o fluxo, a conversa do Caio, o surto e o terraço ao anoitecer.
func _capture_siege() -> void:
	var street := SIEGE_STREET_SCENE.instantiate() as GameLevel
	_host.add_child(street)
	await _frames.call(10)
	_move_player(street, Vector2(16.0, 1.6))
	await _frames.call(90)
	await _capture.call("contra_o_fluxo")
	street.queue_free()
	await _frames.call(2)
	Story.state.set_flag(&"marco_geladeira")
	var home := SIEGE_HOME_SCENE.instantiate() as GameLevel
	_host.add_child(home)
	await _frames.call(120)
	await _capture.call("fala_logo")
	home.queue_free()
	await _frames.call(2)
	var hall := SURGE_HALL_SCENE.instantiate() as GameLevel
	_host.add_child(hall)
	await _frames.call(10)
	(hall.piece("PertoDaZelia") as TriggerZone).entered.emit(hall.player)
	await _frames.call(SURGE_START)
	await _capture.call("surto")
	hall.queue_free()
	await _frames.call(2)
	Engine.time_scale = 1.0
	Story.state.set_flag(&"marco_terraco")
	var roof := ROOF_SCENE.instantiate() as GameLevel
	_host.add_child(roof)
	await _frames.call(10)
	_move_player(roof, Vector2(10.0, 13.0))
	await _frames.call(60)
	await _capture.call("terraco")
	roof.queue_free()
	await _frames.call(2)
	Story.state.set_flag(&"marco_anoitecer")
	var night := ROOF_SCENE.instantiate() as GameLevel
	_host.add_child(night)
	await _frames.call(10)
	_move_player(night, Vector2(11.0, 9.0))
	await _frames.call(30)
	await _capture.call("terraco_noite")
	night.queue_free()
	await _frames.call(2)


# O bairro aberto: a praça, a aba Mapa e o Açougueiro no fundo do mercado.
func _capture_neighborhood() -> void:
	Story.state.set_flag(&"prologo_concluido")
	var town := NEIGHBORHOOD_SCENE.instantiate() as GameLevel
	_host.add_child(town)
	await _frames.call(10)
	_move_player(town, Vector2(46.0, 26.0))
	await _frames.call(200)
	await _capture.call("bairro")
	town.menus.character.open_tab(CharacterMenu.Tab.MAP)
	await _frames.call(10)
	await _capture.call("bairro_mapa")
	town.menus.character.close_menu()
	await _frames.call(10)
	_move_player(town, Vector2(73.8, 48.8))
	(town.piece("Acougue") as TriggerZone).entered.emit(town.player)
	await _frames.call(70)
	await _capture.call("acougueiro")
	town.queue_free()
	await _frames.call(2)


func _move_player(level: GameLevel, at_m: Vector2) -> void:
	level.player.global_position = at_m * GameConfig.PX_PER_M
	level.player.reset_physics_interpolation()
	level.camera.snap()
