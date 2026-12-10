class_name SaveSlotsScreen
extends VBoxContainer
## Os espaços de salvamento no menu principal (UI03 e RF11): Novo jogo, Carregar e
## Importar ou exportar save (RF11.3). Dois níveis (UI05): a lista e as ações da linha
## escolhida. Substituir pede um segundo aperto.
##
## Em Novo jogo e Carregar, cada espaço com save tem uma lixeira à frente: o mouse clica
## nela, e o teclado ou o controle chega nela com a seta para a esquerda. Apagar, pela
## lixeira ou pela ação Apagar do espaço, pergunta com todas as letras ("Apagar para
## sempre" ou "Cancelar", que vem marcado).
##
## Esta tela só mexe nos arquivos (apagar, exportar, importar). Começar e carregar uma
## partida são pedidos a quem abriu a tela.

## Emitido quando o nível ou a lista mostrada muda, para o rodapé.
signal section_changed
signal start_requested(slot: int, permadeath: bool)
signal load_requested(slot: int)

enum Mode { NEW_GAME, LOAD, TRANSFER }
enum Level { LIST, ACTIONS }

const SLOT_PREFIX: String = "espaco_"
const EXPORT_PREFIX: String = "exportar_"
const IMPORT_PREFIX: String = "importar_"
const IMPORT_SECTION := &"secao_importar"
const START := &"comecar"
const START_PERMADEATH := &"comecar_permadeath"
const LOAD := &"carregar"
const ERASE := &"apagar"
const ERASE_YES := &"apagar_sim"
const ERASE_NO := &"apagar_nao"
const TARGET_PREFIX: String = "para_"
const TITLES: Dictionary = {
	Mode.NEW_GAME: "Novo jogo",
	Mode.LOAD: "Carregar",
	Mode.TRANSFER: "Importar ou exportar save",
}
const CONFIRM_AGAIN: String = "confirme de novo"
const CONFIRM_OVERWRITE: String = "já exportado: confirme para substituir"
const ROW_WIDTH: float = 560.0

var mode: Mode = Mode.NEW_GAME

var _level: Level = Level.LIST
var _title: Label
var _detail: Label
var _feedback: Label
var _list: MenuList = MenuList.new()
var _actions: MenuList = MenuList.new()
var _list_view: MenuListView
var _actions_view: MenuListView
var _row: StringName = &""
var _imports: PackedStringArray = PackedStringArray()
# A ação que já foi confirmada uma vez e espera a segunda (substituir).
var _armed_action: StringName = &""
# As ações mostram a pergunta de apagar o espaço da linha escolhida.
var _asking_erase: bool = false
# A pergunta veio da lixeira: Cancelar e Voltar levam de volta a ela, na lista.
var _erase_from_list: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 10)
	_title = MenuStyle.title("")
	add_child(_title)
	_detail = MenuStyle.label("", MenuStyle.HINT_SIZE)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.x = ROW_WIDTH
	add_child(_detail)
	_list.changed.connect(_on_selection_changed)
	_actions.changed.connect(_on_selection_changed)
	_list_view = MenuListView.new(true, ROW_WIDTH)
	_list_view.bind(_list)
	_list_view.activated.connect(confirm)
	_list_view.side_activated.connect(_ask_erase_from_list)
	add_child(_list_view)
	_actions_view = MenuListView.new(true, ROW_WIDTH)
	_actions_view.bind(_actions)
	_actions_view.activated.connect(confirm)
	add_child(_actions_view)
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.x = ROW_WIDTH
	add_child(_feedback)
	visible = false


## Abre a tela no modo `new_mode`, na lista.
func open(new_mode: Mode) -> void:
	mode = new_mode
	visible = true
	_feedback.text = ""
	_title.text = TITLES[mode]
	_show_list()
	_list.select_first()


## Lê os botões. Devolve falso quando o jogador voltou da lista: quem abriu deve fechar.
func read_input() -> bool:
	var active := _list if _level == Level.LIST else _actions
	if MenuInput.back():
		if _level == Level.ACTIONS:
			_back_to_list()
			return true
		visible = false
		section_changed.emit()
		return false
	if MenuInput.up():
		active.move(-1)
		_disarm()
	elif MenuInput.down():
		active.move(1)
		_disarm()
	elif _level == Level.LIST and MenuInput.left():
		_list.focus_side(true)
	elif _level == Level.LIST and MenuInput.right():
		_list.focus_side(false)
	elif MenuInput.accept():
		if _level == Level.LIST and _list.on_side:
			_ask_erase_from_list(_list.selected_id())
		else:
			confirm(active.selected_id())
	return true


## 0 na lista, 1 nas ações de uma linha.
func level() -> int:
	return _level


func list() -> MenuList:
	return _list


func action_list() -> MenuList:
	return _actions


## A vista da lista, para os testes clicarem nas linhas.
func list_view() -> MenuListView:
	return _list_view


func feedback_text() -> String:
	return _feedback.text


func detail_text() -> String:
	return _detail.text


## O botão extra do rodapé: na lista com lixeiras, a seta que chega nelas.
func hint_extra(gamepad: bool) -> String:
	if not visible or _level != Level.LIST:
		return ""
	for index: int in _list.size():
		if _list.item_at(index).side_icon != &"":
			var button := InputPrompts.label(InputScheme.MOVE_LEFT, gamepad)
			# No controle, o nome do analógico sozinho não diz para que lado.
			return "[%s] apagar" % (button + " esquerda" if gamepad else button)
	return ""


## Mostra um retorno na tela, como uma recusa de quem abriu.
func show_feedback(text: String) -> void:
	_feedback.text = text


## Confirma a linha `id`: na lista, abre as ações (ou exporta); nas ações, faz a ação.
func confirm(id: StringName) -> void:
	var active := _list if _level == Level.LIST else _actions
	var item := active.item_at(active.selected)
	if item == null or item.id != id or not item.enabled:
		return
	if _level == Level.ACTIONS:
		_run(id)
	elif String(id).begins_with(EXPORT_PREFIX):
		var slot := _number_after(id, EXPORT_PREFIX)
		# Exportar grava sempre o mesmo nome: um arquivo que já está na pasta (de outro
		# computador, para importar) só é substituído com uma segunda confirmação.
		if Session.store.export_exists(slot) and not _confirmed_twice(id, CONFIRM_OVERWRITE):
			return
		_export(slot)
	else:
		_row = id
		_open_actions()


func _run(id: StringName) -> void:
	var slot := _number_after(_row, SLOT_PREFIX)
	match id:
		START, START_PERMADEATH:
			if Session.store.has(slot) and not _confirmed_twice(id):
				return
			start_requested.emit(slot, id == START_PERMADEATH)
		LOAD:
			load_requested.emit(slot)
		ERASE:
			_ask_erase()
		ERASE_YES:
			var erased := Session.store.erase(slot)
			_feedback.text = (
				"Espaço %d apagado." % (slot + 1) if erased else "Não foi possível apagar."
			)
			_show_list()
		ERASE_NO:
			if _erase_from_list:
				_back_to_list()
			else:
				_asking_erase = false
				_detail.text = ""
				_build_actions()
				_actions.select_id(ERASE)
		_:
			var target := _number_after(id, TARGET_PREFIX)
			if target < 0 or (Session.store.has(target) and not _confirmed_twice(id)):
				return
			_import(target)


# Na primeira vez, só avisa ao lado da linha; na segunda, deixa seguir.
func _confirmed_twice(id: StringName, warning: String = CONFIRM_AGAIN) -> bool:
	if _armed_action == id:
		_armed_action = &""
		return true
	_disarm()
	_armed_action = id
	_active_list().set_value(id, warning)
	return false


# Tira o aviso da confirmação pendente, refazendo a lista onde ele está.
func _disarm() -> void:
	if _armed_action == &"":
		return
	_armed_action = &""
	if _level == Level.ACTIONS:
		_build_actions()
	else:
		_build_list()


# Uma confirmação pendente vale só enquanto a marca fica na linha dela, seja qual for o
# jeito de mudar a marca (teclado, controle ou mouse).
func _on_selection_changed() -> void:
	if _armed_action != &"" and _active_list().selected_id() != _armed_action:
		_disarm()


func _active_list() -> MenuList:
	return _list if _level == Level.LIST else _actions


func _export(slot: int) -> void:
	var problems := PackedStringArray()
	var path := Session.store.export_slot(slot, problems)
	if path.is_empty():
		_feedback.text = "Não exportou: %s." % "; ".join(problems)
	else:
		_feedback.text = "Espaço %d exportado para %s" % [slot + 1, path]
	# O arquivo novo já aparece na lista para importar.
	_build_list()


func _import(slot: int) -> void:
	var file_index := _number_after(_row, IMPORT_PREFIX)
	if file_index < 0 or file_index >= _imports.size():
		return
	var problems := PackedStringArray()
	var failure := Session.store.import_into(_imports[file_index], slot, problems)
	if failure.is_empty():
		var fixed := " (com correções)" if not problems.is_empty() else ""
		_feedback.text = (
			"%s importado para o espaço %d%s." % [_imports[file_index], slot + 1, fixed]
		)
	else:
		_feedback.text = failure
	_show_list()


# A lixeira da linha `id` foi escolhida: a pergunta vem direto, sem as ações do espaço.
func _ask_erase_from_list(id: StringName) -> void:
	if _level != Level.LIST or _list.selected_id() != id:
		return
	var item := _list.item_at(_list.selected)
	if item == null or not item.enabled or item.side_icon == &"":
		return
	_row = id
	_open_actions(true)


# Troca as ações pela pergunta: o espaço, o que tem nele, e que não tem volta.
func _ask_erase() -> void:
	_asking_erase = true
	_armed_action = &""
	_build_actions()
	_actions.select_id(ERASE_NO)


# Volta para a lista; se a pergunta veio da lixeira, a marca volta para ela.
func _back_to_list() -> void:
	var to_trash := _erase_from_list
	_show_list()
	if to_trash:
		_list.select_id(_row)
		_list.focus_side(true)


func _show_list() -> void:
	_level = Level.LIST
	_armed_action = &""
	_asking_erase = false
	_erase_from_list = false
	_actions.clear()
	_actions_view.visible = false
	_list_view.visible = true
	_build_list()
	section_changed.emit()


# Abre as ações da linha `_row`; com `erase_question`, já na pergunta de apagar.
func _open_actions(erase_question: bool = false) -> void:
	_level = Level.ACTIONS
	_feedback.text = ""
	_armed_action = &""
	_asking_erase = erase_question
	_erase_from_list = erase_question
	_list_view.visible = false
	_actions_view.visible = true
	_build_actions()
	if _asking_erase:
		_actions.select_id(ERASE_NO)
	else:
		_actions.select_first()
	section_changed.emit()


func _build_list() -> void:
	var keep := _list.selected_id()
	_list.clear()
	var store := Session.store
	_detail.text = ""
	for slot: int in SaveStore.SLOT_COUNT:
		var summary := store.summary(slot)
		if mode == Mode.TRANSFER:
			var id := StringName(EXPORT_PREFIX + str(slot))
			_list.add(id, "Exportar espaço %d" % (slot + 1), &"", store.has(slot))
			_list.set_value(id, summary)
		else:
			var id := StringName(SLOT_PREFIX + str(slot))
			_list.add(id, "Espaço %d" % (slot + 1), &"", mode == Mode.NEW_GAME or store.has(slot))
			_list.set_value(id, summary)
			if store.has(slot):
				_list.set_side_icon(id, MenuIcons.ERASE)
	if mode == Mode.TRANSFER:
		_add_imports(store)
	if not _list.select_id(keep):
		_list.select_first()


func _add_imports(store: SaveStore) -> void:
	_imports = store.import_names()
	_detail.text = "Pasta: %s" % store.export_folder()
	var section := "Importar da pasta" if not _imports.is_empty() else "Nada para importar na pasta"
	_list.add(IMPORT_SECTION, section, &"", false)
	for index: int in _imports.size():
		_list.add(StringName(IMPORT_PREFIX + str(index)), _imports[index])


func _build_actions() -> void:
	var keep := _actions.selected_id()
	_actions.clear()
	var store := Session.store
	var slot := _number_after(_row, SLOT_PREFIX)
	# A pasta da troca de saves fica à vista; nos outros modos, o detalhe é da pergunta.
	if mode != Mode.TRANSFER:
		_detail.text = ""
	if _asking_erase:
		_detail.text = (
			"Apagar o espaço %d (%s)? Isso não tem volta." % [slot + 1, store.summary(slot)]
		)
		_actions.add(ERASE_YES, "Apagar para sempre")
		_actions.add(ERASE_NO, "Cancelar")
	elif mode == Mode.NEW_GAME:
		var replaces := "substitui o save deste espaço" if store.has(slot) else ""
		_actions.add(START, "Começar")
		_actions.set_value(START, replaces)
		_actions.add(START_PERMADEATH, "Começar em permadeath")
		_actions.set_value(START_PERMADEATH, "morrer apaga o save")
		if store.has(slot):
			_actions.add(ERASE, "Apagar")
	elif mode == Mode.LOAD:
		_actions.add(LOAD, "Carregar")
		_actions.add(ERASE, "Apagar")
	else:
		for target: int in SaveStore.SLOT_COUNT:
			var id := StringName(TARGET_PREFIX + str(target))
			_actions.add(id, "Para o espaço %d" % (target + 1))
			var occupied := "substitui: %s" % store.summary(target)
			_actions.set_value(id, occupied if store.has(target) else "vazio")
	if not _actions.select_id(keep):
		_actions.select_first()


func _number_after(id: StringName, prefix: String) -> int:
	var text := String(id)
	if not text.begins_with(prefix):
		return -1
	var digits := text.substr(prefix.length())
	return digits.to_int() if digits.is_valid_int() else -1
