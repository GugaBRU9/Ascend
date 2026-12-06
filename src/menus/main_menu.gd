class_name MainMenu
extends Control
## Menu principal (UI03), a primeira tela do jogo: Continuar, Novo jogo, Carregar,
## Importar ou exportar save, Opções e Sair.
##
## O salvamento chega na etapa 9. Até lá, Continuar, Carregar e Importar ou exportar
## aparecem apagados e são pulados.

signal new_game_requested
signal quit_requested

const CONTINUE := &"continuar"
const NEW_GAME := &"novo_jogo"
const LOAD := &"carregar"
const TRANSFER := &"importar_exportar"
const OPTIONS := &"opcoes"
const QUIT := &"sair"
const GAME_TITLE: String = "Fragmentos"
const GAME_TITLE_SIZE: int = 54

## Desligado nos testes, para o menu só avisar o pedido em vez de trocar de cena ou
## fechar o jogo.
var acts_on_requests: bool = true

var _list: MenuList = MenuList.new()
var _root: VBoxContainer
var _options: OptionsScreen
var _hint: Label
var _armed: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var floor_color := ColorRect.new()
	floor_color.color = Palette.FLOOR
	floor_color.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(floor_color)
	var column := MenuStyle.centered_panel(self)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 12)
	column.add_child(_root)
	_root.add_child(MenuStyle.label(GAME_TITLE, GAME_TITLE_SIZE))
	_list.add(CONTINUE, "Continuar", MenuIcons.CONTINUE, false)
	_list.add(NEW_GAME, "Novo jogo", MenuIcons.NEW_GAME)
	_list.add(LOAD, "Carregar", MenuIcons.LOAD, false)
	_list.add(TRANSFER, "Importar ou exportar save", MenuIcons.TRANSFER, false)
	_list.add(OPTIONS, "Opções", MenuIcons.OPTIONS)
	_list.add(QUIT, "Sair", MenuIcons.QUIT)
	var view := MenuListView.new()
	view.bind(_list)
	view.activated.connect(_activate)
	_root.add_child(view)
	_options = OptionsScreen.new()
	_options.section_changed.connect(_refresh_hint)
	column.add_child(_options)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


func _ready() -> void:
	# Quem chega aqui vindo do jogo pausado não traz a pausa junto.
	GamePause.reset()
	InputDevice.device_changed.connect(_on_device_changed)
	_refresh_hint()
	GameLog.info("menu", "Menu principal carregado.")


## 0 na lista do menu, 1 na lista das Opções e 2 no detalhe de uma opção (UI05).
func level() -> int:
	if not _options.visible:
		return 0
	return 1 if _options.section == OptionsScreen.Section.LIST else 2


func selected_id() -> StringName:
	return _options.selected_id() if _options.visible else _list.selected_id()


## Os nomes das opções ligadas, na ordem em que aparecem.
func enabled_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	for index: int in _list.size():
		var item := _list.item_at(index)
		if item.enabled:
			labels.append(item.label)
	return labels


## Lê os botões a cada quadro. O(1).
func _process(_delta: float) -> void:
	if not _armed:
		_armed = MenuInput.can_arm()
		return
	if _options.visible:
		if not _options.read_input():
			_root.visible = true
		return
	if MenuInput.up():
		_list.move(-1)
	elif MenuInput.down():
		_list.move(1)
	elif MenuInput.accept():
		_activate(_list.selected_id())


func _activate(id: StringName) -> void:
	match id:
		NEW_GAME:
			new_game_requested.emit()
			if acts_on_requests:
				_start_game()
		OPTIONS:
			_root.visible = false
			_options.open()
		QUIT:
			quit_requested.emit()
			if acts_on_requests:
				get_tree().quit()


func _start_game() -> void:
	var error := get_tree().change_scene_to_file(ScenePaths.GAME)
	if error != OK:
		GameLog.error("menu", "Não foi possível abrir o jogo (erro %d)." % error)


func _refresh_hint() -> void:
	var gamepad := InputDevice.is_gamepad()
	_hint.text = _options.hint(gamepad) if _options.visible else MenuInput.hint(gamepad)


func _on_device_changed(_device: int) -> void:
	_refresh_hint()
