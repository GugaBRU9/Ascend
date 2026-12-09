class_name RestMenu
extends MenuLayer
## Menu do ponto de descanso (UI03 e SB11): Salvar, Descansar, Bancada, Redistribuir pontos
## e Viajar. Abre ao Interagir num ponto de descanso e pausa o jogo. Dois níveis (UI05): a
## lista e, em Viajar, os destinos descobertos (SB12).
##
## Bancada e Redistribuir pontos fecham este menu e pedem o outro a quem cuida dos menus.

signal workbench_requested
signal respec_requested
## O grupo descansou no ponto `point` (antes de salvar, para quem conduz a cena marcar a
## história e o save já sair com isso).
signal rested(point: RestPoint, result: RestRule.Result)

enum Level { LIST, TRAVEL }

const SAVE := &"salvar"
const REST := &"descansar"
const WORKBENCH := &"bancada"
const RESPEC := &"redistribuir"
const TRAVEL := &"viajar"
const DESTINATION_PREFIX: String = "destino_"
const REST_COST: String = "1 água e 1 comida por pessoa"
## Com todos de vida cheia, descansar só salva: gastar água e comida não mudaria nada.
const REST_NOT_NEEDED: String = "todos de vida cheia: só salva"
const NOTHING_SPENT: String = "Todos de vida cheia: nada gasto"
const ROW_WIDTH: float = 460.0

var director: SaveDirector
var party: Party
## Falso até a mancha despertar (Awakening): a bancada e a redistribuição ficam apagadas.
var rpg_unlocked: bool = true

var _point: RestPoint
var _level: Level = Level.LIST
var _list: MenuList = MenuList.new()
var _destinations: MenuList = MenuList.new()
var _title: Label
var _feedback: Label
var _view: MenuListView
var _destinations_view: MenuListView
var _hint: Label


func _init() -> void:
	super()
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	_title = MenuStyle.title("")
	column.add_child(_title)
	_list.add(SAVE, "Salvar")
	_list.add(REST, "Descansar")
	_list.add(WORKBENCH, "Bancada")
	_list.add(RESPEC, "Redistribuir pontos")
	_list.add(TRAVEL, "Viajar")
	_view = MenuListView.new(true, ROW_WIDTH)
	_view.bind(_list)
	_view.activated.connect(confirm)
	column.add_child(_view)
	_destinations_view = MenuListView.new(true, ROW_WIDTH)
	_destinations_view.bind(_destinations)
	_destinations_view.activated.connect(confirm)
	_destinations_view.visible = false
	column.add_child(_destinations_view)
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.x = ROW_WIDTH
	column.add_child(_feedback)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


## Abre o menu do ponto `point` e o marca como descoberto. Falso sem `director` ou se já
## está aberto.
func open_at(point: RestPoint) -> bool:
	if director == null or point == null or is_open():
		return false
	_point = point
	director.discover(point)
	return open_menu()


## 0 na lista, 1 nos destinos da viagem.
func level() -> int:
	return _level


func point() -> RestPoint:
	return _point


func list() -> MenuList:
	return _list


func destination_list() -> MenuList:
	return _destinations


func feedback_text() -> String:
	return _feedback.text


## Faz a ação `id`: uma linha da lista ou um destino.
func confirm(id: StringName) -> void:
	if not is_open():
		return
	var active := _list if _level == Level.LIST else _destinations
	var index := active.selected
	var item := active.item_at(index)
	if item == null or item.id != id or not item.enabled:
		return
	if _level == Level.TRAVEL:
		_go_to(id)
		return
	match id:
		SAVE:
			_feedback.text = director.save_at(_point)
		REST:
			_feedback.text = _rest()
		WORKBENCH:
			workbench_requested.emit()
			close_menu()
		RESPEC:
			respec_requested.emit()
			close_menu()
		TRAVEL:
			_open_destinations()
	_refresh_rows()


func _on_opened() -> void:
	_feedback.text = ""
	_title.text = _point.display_name if _point != null else "Ponto de descanso"
	_show_list()
	_list.select_first()


func _read_input() -> void:
	var active := _list if _level == Level.LIST else _destinations
	if MenuInput.back():
		if _level == Level.TRAVEL:
			_feedback.text = ""
			_show_list()
		else:
			close_menu()
	elif MenuInput.up():
		active.move(-1)
	elif MenuInput.down():
		active.move(1)
	elif MenuInput.accept():
		confirm(active.selected_id())


func _refresh_hint() -> void:
	_hint.text = MenuInput.hint(InputDevice.is_gamepad())


# SB08: o descanso salva mesmo sem água e comida; só a vida não volta. Uma refeição do
# grupo (o jantar em casa) gasta mesmo com todos de vida cheia.
func _rest() -> String:
	var group := _group()
	if not _spends(group):
		rested.emit(_point, RestRule.Result.new())
		return "%s. %s" % [NOTHING_SPENT, director.save_at(_point)]
	var result := RestRule.rest(group, _point.pantry(Story.state))
	rested.emit(_point, result)
	return "%s. %s" % [RestRule.summary(result), director.save_at(_point)]


func _spends(group: Array[Survivor]) -> bool:
	return (_point != null and _point.shared_meal) or RestRule.anyone_hurt(group)


func _go_to(id: StringName) -> void:
	var target_id := StringName(String(id).substr(DESTINATION_PREFIX.length()))
	var target: RestPoint = null
	for candidate: RestPoint in director.destinations(_point):
		if candidate.point_id == target_id:
			target = candidate
	var trip := director.travel(_point, target)
	if trip.moved:
		Notices.post(trip.text)
		close_menu()
	else:
		_feedback.text = trip.text


func _show_list() -> void:
	_level = Level.LIST
	_view.visible = true
	_destinations_view.visible = false
	_refresh_rows()
	_refresh_hint()


func _open_destinations() -> void:
	_feedback.text = ""
	_destinations.clear()
	for target: RestPoint in director.destinations(_point):
		var id := StringName(DESTINATION_PREFIX + String(target.point_id))
		_destinations.add(id, target.display_name)
		_destinations.set_value(id, REST_COST)
	_level = Level.TRAVEL
	_view.visible = false
	_destinations_view.visible = true
	_destinations.select_first()
	_refresh_hint()


func _refresh_rows() -> void:
	var has_slot := Session.has_slot()
	_list.set_enabled(SAVE, has_slot)
	_list.set_value(SAVE, "espaço %d" % (Session.slot + 1) if has_slot else "sem espaço de save")
	_list.set_value(REST, REST_COST if _spends(_group()) else REST_NOT_NEEDED)
	_list.set_enabled(WORKBENCH, rpg_unlocked)
	_list.set_enabled(RESPEC, rpg_unlocked)
	var places := director.destinations(_point).size() if director != null else 0
	_list.set_enabled(TRAVEL, places > 0)
	_list.set_value(TRAVEL, "%d %s" % [places, "lugar" if places == 1 else "lugares"])


func _group() -> Array[Survivor]:
	var group: Array[Survivor] = []
	if party != null:
		group = party.survivors()
	return group
