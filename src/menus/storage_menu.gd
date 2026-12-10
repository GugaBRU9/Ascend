class_name StorageMenu
extends MenuLayer
## A tela de um armazém do cenário (a geladeira, o armário de casa): pega e guarda itens.
##
## Um nível só (UI05): "Pegar tudo" no alto, depois o que está guardado e, embaixo, o que
## está na mochila do protagonista. Confirmar numa linha de dentro pega a pilha inteira;
## numa linha da mochila, guarda. O que não couber fica onde estava, com o aviso. A lista
## rola quando não cabe.

## Algo da mochila foi guardado no armazém de `cache` (a cena acompanha o tutorial).
signal stored(cache: SupplyCache, item: ItemData)

const TAKE_ALL := &"pegar_tudo"
const INSIDE_HEADER := &"secao_dentro"
const BACKPACK_HEADER := &"secao_mochila"
const INSIDE_PREFIX: String = "dentro_"
const BACKPACK_PREFIX: String = "mochila_"
const LIST_WIDTH: float = 520.0
## Altura da parte da lista que aparece de uma vez, em pixels: cerca de 14 linhas.
const LIST_HEIGHT: float = 300.0
const FULL_BACKPACK: String = "Sua mochila está cheia."
const FULL_STORAGE: String = "Não cabe mais nada aqui."
## Marca da história de quem já viu a dica da primeira vez num armazém.
const TIP_FLAG: StringName = &"dica_armazem"
## A dica da primeira vez, com os botões: escolher e confirmar.
const TIP: String = (
	"Primeira vez num armazém: [%s] escolha uma linha e [%s] pega o que está dentro ou"
	+ " guarda o que está na mochila."
)

@export var player: Player

var _cache: SupplyCache
var _list: MenuList = MenuList.new()
var _title: Label
var _feedback: Label
var _hint: Label
var _tip: Label
var _view: MenuListView
var _scroll: ScrollContainer
# O nome e a quantidade da última pilha passada, para o retorno.
var _last_moved: String = ""


func _init() -> void:
	super()
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	_title = MenuStyle.title("")
	column.add_child(_title)
	_tip = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size.x = LIST_WIDTH
	_tip.visible = false
	column.add_child(_tip)
	column.add_child(
		MenuStyle.label(
			"Confirme numa linha de dentro para pegar; numa da mochila, para guardar.",
			MenuStyle.HINT_SIZE,
			Palette.HUD_DIM
		)
	)
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	column.add_child(_feedback)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(LIST_WIDTH + 12.0, LIST_HEIGHT)
	column.add_child(_scroll)
	_view = MenuListView.new(true, LIST_WIDTH)
	_view.bind(_list)
	_view.activated.connect(_activate)
	_scroll.add_child(_view)
	_list.changed.connect(_follow_selection)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


## Abre a tela do armazém de `cache`. Falso se ele não é um armazém ou se falta quem pega.
func open_storage(cache: SupplyCache) -> bool:
	if cache == null or not cache.is_storage() or not is_instance_valid(player):
		return false
	_cache = cache
	return open_menu()


func list() -> MenuList:
	return _list


func feedback_text() -> String:
	return _feedback.text


func title_text() -> String:
	return _title.text


## A dica da primeira vez, ou vazio se ela não aparece nesta abertura.
func tip_text() -> String:
	return _tip.text if _tip.visible else ""


## Pega a pilha do espaço `slot` do armazém para a mochila. Devolve quantas unidades vieram.
func take(slot: int) -> int:
	var moved := _move(_cache.storage(), slot, _backpack(), FULL_BACKPACK)
	if moved > 0:
		_feedback.text = "Pegou: %s." % _last_moved
	_rebuild()
	return moved


## Guarda a pilha do espaço `slot` da mochila no armazém. Devolve quantas unidades foram.
func store(slot: int) -> int:
	var stack := _backpack().stack_at(slot)
	var item: ItemData = stack.item if stack != null else null
	var moved := _move(_backpack(), slot, _cache.storage(), FULL_STORAGE)
	if moved > 0:
		_feedback.text = "Guardou: %s." % _last_moved
		stored.emit(_cache, item)
	_rebuild()
	return moved


## Pega tudo o que cabe na mochila. Devolve quantas unidades vieram.
func take_all() -> int:
	var box := _cache.storage()
	var total := 0
	var names := PackedStringArray()
	for slot: int in Backpack.SLOTS:
		if box.stack_at(slot) == null:
			continue
		var moved := _move(box, slot, _backpack(), FULL_BACKPACK)
		if moved > 0:
			total += moved
			names.append(_last_moved)
	if total > 0 and box.is_empty():
		_feedback.text = "Pegou: %s." % ", ".join(names)
	elif total > 0:
		_feedback.text = "Pegou: %s. %s" % [", ".join(names), FULL_BACKPACK]
	_rebuild()
	return total


# Passa a pilha do espaço `slot` de `from` para `to`, com a água de um recipiente. O que
# não couber fica em `from`, e `full_text` vai para o retorno. Devolve quantas passaram.
func _move(from: Backpack, slot: int, to: Backpack, full_text: String) -> int:
	var stack := from.stack_at(slot)
	if stack == null:
		return 0
	var item := stack.item
	var water := stack.water_left if item.tracks_water() else -1
	var moved := to.add(item, stack.count, water)
	if moved <= 0:
		_feedback.text = full_text
		return 0
	from.remove_at(slot, moved)
	_last_moved = "%s x%d" % [item.display_name, moved]
	return moved


func _on_opened() -> void:
	_title.text = _cache.title()
	_feedback.text = ""
	# Na primeira vez num armazém, a dica com os botões fica no alto da tela.
	_tip.visible = not Story.state.has_flag(TIP_FLAG)
	if _tip.visible:
		_tip.text = MenuInput.first_time_tip(TIP, InputDevice.is_gamepad())
		Story.state.set_flag(TIP_FLAG)
	_rebuild()
	_list.select_first()


func _read_input() -> void:
	if MenuInput.back():
		close_menu()
	elif MenuInput.up():
		_list.move(-1)
	elif MenuInput.down():
		_list.move(1)
	elif MenuInput.accept():
		_activate(_list.selected_id())


func _refresh_hint() -> void:
	_hint.text = MenuInput.hint(InputDevice.is_gamepad())


func _activate(id: StringName) -> void:
	var text := String(id)
	if id == TAKE_ALL:
		take_all()
	elif text.begins_with(INSIDE_PREFIX):
		take(text.substr(INSIDE_PREFIX.length()).to_int())
	elif text.begins_with(BACKPACK_PREFIX):
		store(text.substr(BACKPACK_PREFIX.length()).to_int())


# "Pegar tudo", o que está guardado e o que está na mochila, uma linha por pilha. Depois
# de mexer, a marca fica na mesma posição, ou na linha ligada mais perto. O(n).
func _rebuild() -> void:
	var keep := _list.selected
	_list.clear()
	var box := _cache.storage()
	_list.add(TAKE_ALL, "Pegar tudo", MenuIcons.CONTINUE, not box.is_empty())
	_list.add(
		INSIDE_HEADER, "Aqui dentro" if not box.is_empty() else "Aqui dentro: vazio", &"", false
	)
	_add_stacks(box, INSIDE_PREFIX)
	var backpack := _backpack()
	var header := "Na sua mochila" if not backpack.is_empty() else "Na sua mochila: nada"
	_list.add(BACKPACK_HEADER, header, &"", false)
	_add_stacks(backpack, BACKPACK_PREFIX)
	_select_near(keep)


# Marca a linha ligada mais perto de `index`: ela mesma, depois as de baixo, depois as de
# cima. O(n).
func _select_near(index: int) -> void:
	if index < 0:
		return
	var start := mini(index, _list.size() - 1)
	for candidate: int in range(start, _list.size()):
		if _list.item_at(candidate).enabled:
			_list.select(candidate)
			return
	for candidate: int in range(start - 1, -1, -1):
		if _list.item_at(candidate).enabled:
			_list.select(candidate)
			return


func _add_stacks(box: Backpack, prefix: String) -> void:
	for slot: int in Backpack.SLOTS:
		var stack := box.stack_at(slot)
		if stack == null:
			continue
		var id := StringName(prefix + str(slot))
		_list.add(id, stack.item.display_name)
		_list.set_value(id, "x%d" % stack.count)


# Rola a lista até a linha marcada, depois que ela foi montada.
func _follow_selection() -> void:
	var index := _list.selected
	if index >= 0 and index < _view.get_child_count():
		_scroll.ensure_control_visible.call_deferred(_view.get_child(index) as Control)


func _backpack() -> Backpack:
	return player.survivor.backpack
