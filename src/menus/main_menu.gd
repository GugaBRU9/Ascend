class_name MainMenu
extends Control
## Menu principal (UI03), a primeira tela do jogo: Continuar, Novo jogo, Carregar,
## Apagar save, Importar ou exportar save, Opções e Sair.
##
## Continuar carrega o jogo salvo por último e só vale com algum save. Novo jogo, Carregar,
## Apagar save e Importar ou exportar abrem os espaços de salvamento (`SaveSlotsScreen`);
## Carregar e Apagar save só valem com algum save. Antes de trocar de cena, a partida fica
## pronta na `Session`.

## Uma partida nova foi preparada na `Session` (espaço e modo escolhidos).
signal new_game_requested
## Um jogo salvo foi preparado na `Session` para a cena do jogo aplicar.
signal load_requested
signal quit_requested

const CONTINUE := &"continuar"
const NEW_GAME := &"novo_jogo"
const LOAD := &"carregar"
const ERASE := &"apagar_save"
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
var _slots: SaveSlotsScreen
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
	_list.add(CONTINUE, "Continuar", MenuIcons.CONTINUE)
	_list.add(NEW_GAME, "Novo jogo", MenuIcons.NEW_GAME)
	_list.add(LOAD, "Carregar", MenuIcons.LOAD)
	_list.add(ERASE, "Apagar save", MenuIcons.ERASE)
	_list.add(TRANSFER, "Importar ou exportar save", MenuIcons.TRANSFER)
	_list.add(OPTIONS, "Opções", MenuIcons.OPTIONS)
	_list.add(QUIT, "Sair", MenuIcons.QUIT)
	var view := MenuListView.new()
	view.bind(_list)
	view.activated.connect(_activate)
	_root.add_child(view)
	_options = OptionsScreen.new()
	_options.section_changed.connect(_refresh_hint)
	column.add_child(_options)
	_slots = SaveSlotsScreen.new()
	_slots.section_changed.connect(_on_slots_changed)
	_slots.start_requested.connect(_start_new)
	_slots.load_requested.connect(_load)
	column.add_child(_slots)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


func _ready() -> void:
	# Quem chega aqui vindo do jogo pausado não traz a pausa junto.
	GamePause.reset()
	if ReleaseCheck.requested():
		visible = false
		add_child(ReleaseCheck.new())
		return
	InputDevice.device_changed.connect(_on_device_changed)
	_refresh_enabled()
	_list.select_first()
	_refresh_hint()
	GameLog.info("menu", "Menu principal carregado.")


## 0 na lista do menu; 1 na lista das Opções ou dos espaços; 2 no detalhe (UI05).
func level() -> int:
	if _slots.visible:
		return 1 + _slots.level()
	if not _options.visible:
		return 0
	return 1 if _options.section == OptionsScreen.Section.LIST else 2


func selected_id() -> StringName:
	if _slots.visible:
		var active := _slots.list() if _slots.level() == 0 else _slots.action_list()
		return active.selected_id()
	return _options.selected_id() if _options.visible else _list.selected_id()


## A tela dos espaços de salvamento, para os testes.
func slots() -> SaveSlotsScreen:
	return _slots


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
	if _slots.visible:
		if not _slots.read_input():
			_show_root()
		return
	if MenuInput.up():
		_list.move(-1)
	elif MenuInput.down():
		_list.move(1)
	elif MenuInput.accept():
		_activate(_list.selected_id())


func _activate(id: StringName) -> void:
	match id:
		CONTINUE:
			var problems := PackedStringArray()
			if Session.continue_latest(problems):
				_announce_load()
			else:
				GameLog.warning("menu", "Continuar falhou: %s." % "; ".join(problems))
				_refresh_enabled()
		NEW_GAME:
			_open_slots(SaveSlotsScreen.Mode.NEW_GAME)
		LOAD:
			_open_slots(SaveSlotsScreen.Mode.LOAD)
		ERASE:
			_open_slots(SaveSlotsScreen.Mode.ERASE_SAVE)
		TRANSFER:
			_open_slots(SaveSlotsScreen.Mode.TRANSFER)
		OPTIONS:
			_root.visible = false
			_options.open()
		QUIT:
			quit_requested.emit()
			if acts_on_requests:
				get_tree().quit()


func _open_slots(mode: SaveSlotsScreen.Mode) -> void:
	_root.visible = false
	_slots.open(mode)


func _show_root() -> void:
	_root.visible = true
	_refresh_enabled()
	_refresh_hint()


# Continuar só vale com um save que abre; Carregar, com algum arquivo, mesmo ilegível, para
# o jogador poder ver e apagar (UX: o que não funciona fica apagado).
func _refresh_enabled() -> void:
	var store := Session.store
	var any := false
	for slot: int in SaveStore.SLOT_COUNT:
		any = any or store.has(slot)
	_list.set_enabled(CONTINUE, any and store.latest() >= 0)
	_list.set_enabled(LOAD, any)
	_list.set_enabled(ERASE, any)


func _start_new(slot: int, permadeath: bool) -> void:
	if not Session.start_new(slot, permadeath):
		return
	new_game_requested.emit()
	if acts_on_requests:
		_start_game()


func _load(slot: int) -> void:
	var problems := PackedStringArray()
	if Session.load_slot(slot, problems):
		_announce_load()
	else:
		_slots.show_feedback("Não abriu: %s." % "; ".join(problems))


func _announce_load() -> void:
	load_requested.emit()
	if acts_on_requests:
		_start_game()


func _on_slots_changed() -> void:
	_refresh_hint()


func _start_game() -> void:
	var error := get_tree().change_scene_to_file(Session.scene_to_open())
	if error != OK:
		GameLog.error("menu", "Não foi possível abrir o jogo (erro %d)." % error)


func _refresh_hint() -> void:
	var gamepad := InputDevice.is_gamepad()
	_hint.text = _options.hint(gamepad) if _options.visible else MenuInput.hint(gamepad)


func _on_device_changed(_device: int) -> void:
	_refresh_hint()
