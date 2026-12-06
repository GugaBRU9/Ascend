class_name GameMenus
extends Node
## Os menus que abrem a partir do jogo (UI04): Pausa (Esc ou Start) e Personagem (Tab ou
## Select; M abre direto no Mapa). Cuida de qual está aberto e dos botões que abrem e
## fecham.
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

var pause: PauseMenu
var character: CharacterMenu

var _character_button: TapOrHold = TapOrHold.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause = PauseMenu.new()
	pause.main_menu_requested.connect(main_menu_requested.emit)
	add_child(pause)
	character = CharacterMenu.new()
	add_child(character)


func _ready() -> void:
	character.player = player
	character.party = party
	character.item_field = item_field


func is_any_open() -> bool:
	return pause.is_open() or character.is_open()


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
