class_name CraftingMenu
extends MenuLayer
## A tela de uma estação de crafting comum (UI03, CR05, CR09 a CR11): fogão, balcão.
##
## Lista os ingredientes e ferramentas que o grupo carrega (remédios e água ficam de fora);
## confirmar num item o põe na mistura ou o tira dela, e "Combinar", sempre a primeira
## linha, tenta. Não há receitas na tela (CR05): o resultado é um item novo ou uma fala do
## protagonista explicando por que não deu (CR09). Um nível só (UI05). A lista rola quando
## não cabe.

## Uma combinação deu certo na estação `station` e fez `result`.
signal crafted(station: CraftStation, result: ItemData)

const COMBINE := &"combinar"
const ITEM_PREFIX: String = "item_"
## Quantos itens diferentes vão na mesma mistura.
const MAX_SELECTED: int = 4
const LIST_WIDTH: float = 520.0
## Altura da parte da lista que aparece de uma vez, em pixels: cerca de 14 linhas.
const LIST_HEIGHT: float = 300.0
const FEEDBACK_HEIGHT: float = 44.0
## Categorias que não vão ao fogão nem ao balcão.
const LEFT_OUT: Array[ItemData.Category] = [
	ItemData.Category.MEDICINE, ItemData.Category.WATER, ItemData.Category.FRAGMENT
]
const IN_MIX: String = "na mistura"
const NOTHING: String = "nada"
const FULL_MIX: String = "No máximo %d coisas de cada vez."
const DISCOVERY_NOTICE: String = "Descoberta: %s"
## Dito na própria tela, que cobre o canto dos avisos enquanto está aberta.
const NEW_IN_CATALOG: String = "Novo no catálogo."
## Marca da história de quem já viu a dica da primeira vez nesta tela.
const TIP_FLAG: StringName = &"dica_crafting"
## A dica da primeira vez, com os botões: escolher, pôr na mistura e combinar.
const TIP: String = (
	"Primeira vez aqui: [%s] escolha um ingrediente e [%s] ponha na mistura; depois,"
	+ " Combinar, no alto."
)
## Numa área de tutorial, errar não gasta nada (CR10).
const TUTORIAL_TIP: String = " Aqui, errar não gasta nada."

@export var player: Player
@export var party: Party

var _station: CraftStation
var _book: CraftBook
var _selected: Array[StringName] = []
var _list: MenuList = MenuList.new()
var _title: Label
var _feedback: Label
var _mix: Label
var _hint: Label
var _tip: Label
var _view: MenuListView
var _scroll: ScrollContainer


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
			"Escolha o que juntar e combine. O que der certo vai para o catálogo.",
			MenuStyle.HINT_SIZE,
			Palette.HUD_DIM
		)
	)
	# O retorno da última tentativa fica no alto, sempre à vista (CR09).
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size = Vector2(LIST_WIDTH, FEEDBACK_HEIGHT)
	column.add_child(_feedback)
	_mix = MenuStyle.label("")
	column.add_child(_mix)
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


## Abre a tela da estação. Devolve falso se a estação não tem livro de receitas válido.
func open_station(station: CraftStation) -> bool:
	if station == null:
		return false
	var book := station.book()
	if book == null or book.station(station.station_id) == null:
		GameLog.error("crafting", "Estação sem receitas: %s." % station.station_id)
		return false
	_station = station
	_book = book
	return open_menu()


func station_name() -> String:
	return _title.text


## Os `id` dos itens na mistura, na ordem em que entraram.
func selected_ids() -> Array[StringName]:
	return _selected.duplicate()


func feedback_text() -> String:
	return _feedback.text


## A dica da primeira vez, ou vazio se ela não aparece nesta abertura.
func tip_text() -> String:
	return _tip.text if _tip.visible else ""


func list() -> MenuList:
	return _list


## Põe o item na mistura ou o tira dela. Devolve se ele ficou na mistura.
func toggle(item_id: StringName) -> bool:
	if _selected.has(item_id):
		_selected.erase(item_id)
		_rebuild()
		return false
	if _selected.size() >= MAX_SELECTED:
		_feedback.text = FULL_MIX % MAX_SELECTED
		return false
	_selected.append(item_id)
	_feedback.text = ""
	_rebuild()
	return true


## Tenta a mistura. Devolve o resultado, já aplicado às mochilas.
func combine() -> CraftOutcome:
	var selection: Array[ItemData] = []
	for item_id: StringName in _selected:
		var item := ItemCatalog.find(item_id)
		if item != null:
			selection.append(item)
	var outcome := CraftRunner.craft(
		_book,
		_station.station_id,
		_station.tutorial,
		selection,
		_group(),
		Story.state,
		_station.has_tool
	)
	_feedback.text = _describe(outcome)
	if outcome.is_made():
		Notices.post(outcome.result.display_name)
		if outcome.discovered:
			Notices.post(DISCOVERY_NOTICE % outcome.result.display_name)
		_selected.clear()
		crafted.emit(_station, outcome.result)
	elif outcome.wasted:
		_selected.clear()
	_rebuild()
	return outcome


func _on_opened() -> void:
	var info := _book.station(_station.station_id)
	_title.text = info.display_name
	_selected.clear()
	_feedback.text = ""
	_show_tip()
	_rebuild()
	_list.select_first()


# Na primeira vez em qualquer estação, a dica com os botões fica no alto da tela.
func _show_tip() -> void:
	_tip.visible = not Story.state.has_flag(TIP_FLAG)
	if not _tip.visible:
		return
	_tip.text = MenuInput.first_time_tip(TIP, InputDevice.is_gamepad())
	if _station.tutorial:
		_tip.text += TUTORIAL_TIP
	Story.state.set_flag(TIP_FLAG)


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
	if id == COMBINE:
		combine()
	elif String(id).begins_with(ITEM_PREFIX):
		toggle(StringName(String(id).substr(ITEM_PREFIX.length())))


# Uma linha por item diferente que o grupo carrega, na ordem das mochilas, e "Combinar"
# no fim. Mantém a marca na mesma linha. O(g·n).
func _rebuild() -> void:
	var keep := _list.selected_id()
	var counts := {}
	var order: Array[ItemData] = []
	for survivor: Survivor in _group():
		for slot: int in Backpack.SLOTS:
			var stack := survivor.backpack.stack_at(slot)
			if stack == null or LEFT_OUT.has(stack.item.category):
				continue
			if not counts.has(stack.item.id):
				counts[stack.item.id] = 0
				order.append(stack.item)
			counts[stack.item.id] += stack.count
	# O que saiu das mochilas sai da mistura.
	for item_id: StringName in _selected.duplicate():
		if not counts.has(item_id):
			_selected.erase(item_id)
	_list.clear()
	_list.add(COMBINE, "Combinar", MenuIcons.CONTINUE)
	_list.set_value(COMBINE, _mix_text())
	for item: ItemData in order:
		var id := StringName(ITEM_PREFIX + String(item.id))
		_list.add(id, item.display_name)
		var value := "x%d" % counts[item.id]
		if _selected.has(item.id):
			value = "%s  · %s" % [value, IN_MIX]
		_list.set_value(id, value)
	_mix.text = "Mistura: %s" % _mix_text()
	if not _list.select_id(keep):
		_list.select_first()


# Rola a lista até a linha marcada, depois que ela foi montada.
func _follow_selection() -> void:
	var index := _list.selected
	if index >= 0 and index < _view.get_child_count():
		_scroll.ensure_control_visible.call_deferred(_view.get_child(index) as Control)


func _mix_text() -> String:
	var names := PackedStringArray()
	for item_id: StringName in _selected:
		names.append(ItemCatalog.name_of(item_id))
	return " + ".join(names) if not names.is_empty() else NOTHING


func _describe(outcome: CraftOutcome) -> String:
	var parts := PackedStringArray()
	if outcome.is_made():
		parts.append("Feito: %s." % outcome.result.display_name)
		if outcome.discovered:
			parts.append(NEW_IN_CATALOG)
	if not outcome.line.is_empty():
		parts.append('"%s"' % outcome.line)
	if outcome.wasted:
		parts.append("Os ingredientes se perderam.")
	return " ".join(parts)


func _group() -> Array[Survivor]:
	if is_instance_valid(party):
		return party.survivors()
	if is_instance_valid(player) and player.survivor != null:
		return [player.survivor]
	return []
