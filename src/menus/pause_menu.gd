class_name PauseMenu
extends MenuLayer
## Menu de Pausa (UI03): Continuar, Opções e Voltar ao menu principal. Abre com Esc ou
## Start e fecha com o mesmo botão ou com Voltar (UI04).
##
## Voltar ao menu principal perde o que não foi salvo (RF10), então pede confirmação: o
## primeiro aperto só avisa ao lado da opção.

## Pedido de voltar ao menu principal. A cena do jogo é quem troca de cena.
signal main_menu_requested

const CONTINUE := &"continuar"
const OPTIONS := &"opcoes"
const MAIN_MENU := &"menu_principal"
const CONFIRM_LEAVE: String = "confirme: o que não foi salvo se perde"

var _list: MenuList = MenuList.new()
var _root: VBoxContainer
var _options: OptionsScreen
var _hint: Label


func _init() -> void:
	super()
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 12)
	column.add_child(_root)
	_root.add_child(MenuStyle.title("Pausa"))
	_list.add(CONTINUE, "Continuar", MenuIcons.CONTINUE)
	_list.add(OPTIONS, "Opções", MenuIcons.OPTIONS)
	_list.add(MAIN_MENU, "Voltar ao menu principal", MenuIcons.HOME)
	_list.changed.connect(_on_list_changed)
	var view := MenuListView.new()
	view.bind(_list)
	view.activated.connect(_activate)
	_root.add_child(view)
	_options = OptionsScreen.new()
	_options.section_changed.connect(_refresh_hint)
	column.add_child(_options)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


## 0 na lista da Pausa, 1 na lista das Opções e 2 no detalhe de uma opção (UI05).
func level() -> int:
	if not _options.visible:
		return 0
	return 1 if _options.section == OptionsScreen.Section.LIST else 2


func selected_id() -> StringName:
	return _options.selected_id() if _options.visible else _list.selected_id()


func list() -> MenuList:
	return _list


func options() -> OptionsScreen:
	return _options


func _on_opened() -> void:
	_disarm()
	_show_root()
	_list.select_first()


func _read_input() -> void:
	if _options.visible:
		if not _options.read_input():
			_show_root()
		return
	if MenuInput.back():
		close_menu()
	elif MenuInput.up():
		_list.move(-1)
		_disarm()
	elif MenuInput.down():
		_list.move(1)
		_disarm()
	elif MenuInput.accept():
		_activate(_list.selected_id())


func _refresh_hint() -> void:
	var gamepad := InputDevice.is_gamepad()
	_hint.text = _options.hint(gamepad) if _options.visible else MenuInput.hint(gamepad)


func _show_root() -> void:
	_options.visible = false
	_root.visible = true
	_refresh_hint()


func _activate(id: StringName) -> void:
	match id:
		CONTINUE:
			close_menu()
		OPTIONS:
			_root.visible = false
			_options.open()
		MAIN_MENU:
			if _list.value_of(MAIN_MENU) == CONFIRM_LEAVE:
				main_menu_requested.emit()
			else:
				_list.set_value(MAIN_MENU, CONFIRM_LEAVE)


func _disarm() -> void:
	_list.set_value(MAIN_MENU, "")


# A confirmação de sair vale só enquanto a marca fica nela: pelo teclado, pelo controle
# ou pelo mouse, sair da linha desarma.
func _on_list_changed() -> void:
	if _list.selected_id() != MAIN_MENU:
		_disarm()
