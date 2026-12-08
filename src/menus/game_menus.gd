class_name GameMenus
extends Node
## Os menus que abrem a partir do jogo (UI04): Pausa (Esc ou Start), Personagem (Tab ou
## Select; M abre direto no Mapa), a estação de crafting (Interagir num fogão ou balcão), a
## bancada do engaste, o ponto de descanso (Interagir numa fogueira) e os armazéns (a
## geladeira e o armário de casa).
## Cuida de qual está aberto e dos botões que abrem e fecham.
##
## Um menu não abre por cima de outro nem de um diálogo. O botão de Personagem tem dois
## usos (UI09): um toque abre o menu; segurar mostra o objetivo e a seta até ele.

## Emitido a cada quadro enquanto o botão de Personagem é segurado.
signal objective_peek_requested
signal main_menu_requested

@export var player: Player
@export var party: Party
## Onde os itens largados pela Mochila vão parar (SB07).
@export var item_field: ItemField
## Quem salva e leva o grupo de um ponto de descanso a outro.
@export var save_director: SaveDirector

var pause: PauseMenu
var character: CharacterMenu
## A tela das estações de crafting comum (fogão, balcão).
var crafting: CraftingMenu
## A bancada do engaste (CR01).
var socket: SocketMenu
## O menu do ponto de descanso (SB11).
var rest: RestMenu
## A tela dos armazéns do cenário: pegar e guardar.
var storage: StorageMenu

var _character_button: TapOrHold = TapOrHold.new()
# O menu que o ponto de descanso pediu, aberto quando ele terminar de fechar.
var _after_rest: Callable = Callable()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause = PauseMenu.new()
	pause.main_menu_requested.connect(main_menu_requested.emit)
	add_child(pause)
	character = CharacterMenu.new()
	add_child(character)
	crafting = CraftingMenu.new()
	add_child(crafting)
	socket = SocketMenu.new()
	add_child(socket)
	rest = RestMenu.new()
	rest.workbench_requested.connect(_queue_after_rest.bind(open_socket))
	rest.respec_requested.connect(_queue_after_rest.bind(open_respec))
	rest.closed.connect(_on_rest_closed)
	add_child(rest)
	storage = StorageMenu.new()
	add_child(storage)


func _ready() -> void:
	character.player = player
	character.party = party
	character.item_field = item_field
	crafting.player = player
	crafting.party = party
	socket.player = player
	socket.party = party
	rest.party = party
	rest.director = save_director
	storage.player = player


func is_any_open() -> bool:
	return (
		pause.is_open()
		or character.is_open()
		or crafting.is_open()
		or socket.is_open()
		or rest.is_open()
		or storage.is_open()
	)


## Abre o menu do ponto de descanso `point`, se nenhum menu ou diálogo está aberto. Ligado
## pela cena ao `interacted` do ponto.
func open_rest(point: RestPoint) -> bool:
	if is_any_open() or GamePause.is_paused():
		return false
	return rest.open_at(point)


## Abre a tela de uma estação de crafting, se nenhum menu ou diálogo está aberto. Ligado
## pela cena ao `interacted` da estação.
func open_crafting(station: CraftStation) -> bool:
	if is_any_open() or GamePause.is_paused():
		return false
	return crafting.open_station(station)


## Abre a tela do armazém `cache`, se nenhum menu ou diálogo está aberto. Ligado pela cena
## ao `storage_requested` do armazém.
func open_storage(cache: SupplyCache) -> bool:
	if is_any_open() or GamePause.is_paused():
		return false
	return storage.open_storage(cache)


## Abre a aba Evolução com a redistribuição de pontos liberada (RF05.1 e SB11), se nenhum
## menu ou diálogo está aberto. O menu do ponto de descanso chama isto.
func open_respec() -> bool:
	if is_any_open() or GamePause.is_paused():
		return false
	character.respec_allowed = true
	if character.open_tab(CharacterMenu.Tab.EVOLUTION):
		return true
	character.respec_allowed = false
	return false


## Abre a bancada do engaste, se nenhum menu ou diálogo está aberto.
func open_socket() -> bool:
	if is_any_open() or GamePause.is_paused():
		return false
	return socket.open_menu()


## Lê os botões que abrem e fecham os menus, mesmo com o jogo pausado. O(1).
func _process(delta: float) -> void:
	var character_pressed := Input.is_action_pressed(InputScheme.CHARACTER)
	if is_any_open():
		_read_close_buttons()
		_character_button.cancel(character_pressed)
		return
	# Um diálogo aberto, ou um menu que ainda espera os botões serem soltos.
	if GamePause.is_paused():
		_character_button.cancel(character_pressed)
		return
	if Input.is_action_just_pressed(InputScheme.PAUSE):
		pause.open_menu()
		return
	if Input.is_action_just_pressed(InputScheme.MAP):
		character.open_tab(CharacterMenu.Tab.MAP)
		return
	if _character_button.update(character_pressed, delta) == TapOrHold.Event.TAP:
		character.open_tab()
	elif _character_button.is_holding():
		objective_peek_requested.emit()


# O mesmo botão que abre também fecha (UI04). No teclado, Esc é ao mesmo tempo Pausa e
# Voltar: ali quem decide é o menu, que sobe um nível por vez.
func _read_close_buttons() -> void:
	var start := (
		Input.is_action_just_pressed(InputScheme.PAUSE)
		and not Input.is_action_just_pressed(MenuInput.BACK)
	)
	if pause.is_armed() and start:
		pause.close_menu()
	elif character.is_armed():
		var same_button := (
			Input.is_action_just_pressed(InputScheme.CHARACTER)
			or Input.is_action_just_pressed(InputScheme.MAP)
		)
		if same_button or start:
			character.close_menu()
	elif crafting.is_armed() and start:
		crafting.close_menu()
	elif socket.is_armed() and start:
		socket.close_menu()
	elif rest.is_armed() and start:
		rest.close_menu()
	elif storage.is_armed() and start:
		storage.close_menu()


func _queue_after_rest(action: Callable) -> void:
	_after_rest = action


# O menu pedido só abre depois que o do ponto de descanso soltou a pausa.
func _on_rest_closed() -> void:
	var action := _after_rest
	_after_rest = Callable()
	if action.is_valid():
		action.call()
