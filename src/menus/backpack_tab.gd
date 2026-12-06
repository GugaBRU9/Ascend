class_name BackpackTab
extends VBoxContainer
## A aba Mochila do menu Personagem (UI03 e SB06): as mochilas do grupo lado a lado, com
## a vida e os ferimentos de cada um, a arma, os atalhos de item rápido e a água e a
## comida do grupo.
##
## Escolher um item abre o detalhe dele, com a descrição e as ações: usar em alguém,
## passar para outra mochila, pôr num atalho e largar (UX05). Voltar retorna à grade.
## A arma e o equipamento como itens de mochila entram com o crafting (etapa 7).

## Emitido quando a aba entra no detalhe de um item ou sai dele.
signal level_changed

const COLUMN_GAP: int = 28
const SLOT_GAP: int = 4
const NAME_SIZE: int = 18
const SMALL_SIZE: int = 13
const ACTION_WIDTH: float = 520.0
const DETAIL_WIDTH: float = 620.0
const EMPTY_SLOT: String = "Espaço vazio"
const NO_WEAPON: String = "nenhuma"

var player: Player
var party: Party
## Onde os itens largados vão parar. Sem ele, a ação de largar fica apagada.
var item_field: ItemField
var cursor: BackpackCursor = BackpackCursor.new()

var _group: Array[Survivor] = []
var _actions: ItemActions = ItemActions.new()
var _action_list: MenuList = MenuList.new()
var _in_detail: bool = false
var _gate: LayoutGate = LayoutGate.new()
# O mouse só marca um espaço depois de sair do lugar onde estava quando a aba abriu: um
# cursor parado em cima da grade não tira a marca do primeiro espaço.
var _mouse_at_open: Vector2 = Vector2.INF
var _grid: HBoxContainer = HBoxContainer.new()
var _detail: VBoxContainer = VBoxContainer.new()
var _status: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE)
var _footer: Label = MenuStyle.label("", SMALL_SIZE, Palette.HUD_DIM)
var _detail_title: Label = MenuStyle.label("", NAME_SIZE)
var _detail_text: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.HUD_DIM)
var _feedback: Label = MenuStyle.label("", SMALL_SIZE, Palette.MENU_ACCENT)
# Por mochila: o nome com a vida, os ferimentos e os 12 espaços.
var _headers: Array[Label] = []
var _injury_labels: Array[Label] = []
var _slot_views: Array[BackpackSlotView] = []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	_grid.add_theme_constant_override("separation", COLUMN_GAP)
	add_child(_grid)
	_detail.add_theme_constant_override("separation", 8)
	_detail.custom_minimum_size.x = DETAIL_WIDTH
	_detail.visible = false
	_detail.add_child(_detail_title)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_detail_text)
	var actions_view := MenuListView.new(true, ACTION_WIDTH)
	actions_view.bind(_action_list)
	actions_view.activated.connect(_run.bind(1))
	_detail.add_child(actions_view)
	_detail.add_child(_feedback)
	add_child(_detail)
	add_child(_status)
	add_child(_footer)
	_actions.dropped.connect(_on_dropped)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_gate.close()


## Monta a aba com o grupo de agora e volta à grade. O(g·n), com g pessoas e n = 12.
func open() -> void:
	_group = _current_group()
	cursor.backpacks = _group.size()
	_actions.group = _group
	_actions.quick_slots = player.quick_slots if is_instance_valid(player) else null
	_actions.can_drop = is_instance_valid(item_field)
	_feedback.text = ""
	_mouse_at_open = get_viewport().get_mouse_position() if is_inside_tree() else Vector2.INF
	_build_columns()
	_set_detail(false)
	_refresh()


## Lê os botões. Devolve verdadeiro quando Voltar foi usado aqui, para sair do detalhe;
## da grade, quem fecha é o menu.
func read_input() -> bool:
	if _in_detail:
		return _read_detail_input()
	var dx := int(MenuInput.right()) - int(MenuInput.left())
	var dy := int(MenuInput.down()) - int(MenuInput.up())
	if (dx != 0 or dy != 0) and cursor.move(dx, dy):
		_refresh()
	elif MenuInput.accept():
		_enter_detail()
	return false


## 0 na grade das mochilas, 1 no detalhe de um item.
func level() -> int:
	return 1 if _in_detail else 0


## O que há no espaço marcado, ou `null`.
func selected_stack() -> ItemStack:
	if cursor.backpack >= _group.size():
		return null
	return _group[cursor.backpack].backpack.stack_at(cursor.slot)


## A lista de ações do detalhe aberto.
func action_list() -> MenuList:
	return _action_list


## Rodapé com os botões desta aba no dispositivo em uso (UI08).
func hint(gamepad: bool) -> String:
	var accept := "A" if gamepad else "Enter"
	if _in_detail:
		return "[%s] confirmar" % accept
	return "[%s] escolher item" % accept


## O conteúdo da aba em linhas de texto, para os testes.
func lines() -> PackedStringArray:
	var result := PackedStringArray(["Arma: %s" % _weapon_name()])
	for survivor: Survivor in _group:
		result.append("%s: %s" % [survivor.display_name, _health_text(survivor)])
		if not survivor.injuries.is_empty():
			result.append("%s: %s" % [survivor.display_name, survivor.injuries.summary()])
		for slot: int in Backpack.SLOTS:
			var stack := survivor.backpack.stack_at(slot)
			if stack != null:
				result.append("%s: %s" % [survivor.display_name, stack.label()])
	result.append(_supplies_text())
	return result


func _read_detail_input() -> bool:
	if MenuInput.back():
		_set_detail(false)
		_refresh()
		return true
	var selected := _action_list.selected_id()
	if MenuInput.up():
		_action_list.move(-1)
	elif MenuInput.down():
		_action_list.move(1)
	elif MenuInput.accept():
		_run(selected, 1)
	elif selected == ItemActions.QUICK and MenuInput.left():
		_run(selected, -1)
	elif selected == ItemActions.QUICK and MenuInput.right():
		_run(selected, 1)
	return false


func _enter_detail() -> void:
	if selected_stack() == null:
		return
	_feedback.text = ""
	_actions.fill(_action_list, cursor.backpack, cursor.slot)
	_set_detail(true)
	_refresh()


# Executa uma ação do detalhe. Se o item acabou ou mudou de mochila, volta à grade.
func _run(id: StringName, step: int) -> void:
	if not _in_detail:
		return
	var text := _actions.run(id, cursor.backpack, cursor.slot, step)
	if not text.is_empty():
		_feedback.text = text
		Notices.post(text)
	if selected_stack() == null:
		_set_detail(false)
	else:
		_actions.fill(_action_list, cursor.backpack, cursor.slot)
		_action_list.select_id(id)
	_refresh()


func _set_detail(shown: bool) -> void:
	var changed := shown != _in_detail
	_in_detail = shown
	_grid.visible = not shown
	_status.visible = not shown
	_detail.visible = shown
	if changed:
		level_changed.emit()


# Um bloco por pessoa: nome e vida, a grade de 4 por 3 e os ferimentos. O(g·n).
func _build_columns() -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_headers.clear()
	_injury_labels.clear()
	_slot_views.clear()
	_gate.close()
	var width := BackpackCursor.COLUMNS * (BackpackSlotView.SIZE + SLOT_GAP) - SLOT_GAP
	for index: int in _group.size():
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		column.custom_minimum_size.x = width
		var header := MenuStyle.label("", NAME_SIZE)
		column.add_child(header)
		_headers.append(header)
		var slots := GridContainer.new()
		slots.columns = BackpackCursor.COLUMNS
		slots.add_theme_constant_override("h_separation", SLOT_GAP)
		slots.add_theme_constant_override("v_separation", SLOT_GAP)
		for slot: int in Backpack.SLOTS:
			var view := BackpackSlotView.new()
			view.hovered.connect(_on_slot_hovered.bind(index, slot))
			view.clicked.connect(_on_slot_clicked.bind(index, slot))
			slots.add_child(view)
			_slot_views.append(view)
		column.add_child(slots)
		# Os ferimentos ficam embaixo da grade, para as grades de todos ficarem alinhadas.
		var injuries := MenuStyle.label("", SMALL_SIZE, Palette.HUD_HEALTH_LOW)
		injuries.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(injuries)
		_injury_labels.append(injuries)
		_grid.add_child(column)


# Atualiza os textos e os espaços com o estado de agora. O(g·n).
func _refresh() -> void:
	for index: int in _group.size():
		var survivor := _group[index]
		_headers[index].text = "%s  %s" % [survivor.display_name, _health_text(survivor)]
		_injury_labels[index].text = _injuries_text(survivor)
		_injury_labels[index].visible = not survivor.injuries.is_empty()
		for slot: int in Backpack.SLOTS:
			var marked := index == cursor.backpack and slot == cursor.slot
			_slot_views[index * Backpack.SLOTS + slot].show_stack(
				survivor.backpack.stack_at(slot), marked
			)
	var stack := selected_stack()
	_status.text = stack.label() if stack != null else EMPTY_SLOT
	_footer.text = (
		"Arma: %s     Atalhos: %s     %s" % [_weapon_name(), _quick_text(), _supplies_text()]
	)
	if stack != null and _in_detail:
		_detail_title.text = (
			"%s · mochila de %s" % [stack.label(), _group[cursor.backpack].display_name]
		)
		_detail_text.text = stack.item.description


func _current_group() -> Array[Survivor]:
	if is_instance_valid(party):
		return party.survivors()
	if is_instance_valid(player) and player.survivor != null:
		return [player.survivor]
	return []


func _weapon_name() -> String:
	if is_instance_valid(player) and player.weapon != null:
		return player.weapon.display_name
	return NO_WEAPON


func _health_text(survivor: Survivor) -> String:
	if survivor.is_down():
		return "no chão"
	var health := survivor.health
	return "%d de %d de vida" % [roundi(health.current), roundi(health.max_health())]


# Cada ferimento, com o efeito e o tratamento, uma linha por ferimento.
func _injuries_text(survivor: Survivor) -> String:
	var texts := PackedStringArray()
	for kind: Injury.Kind in survivor.injuries.kinds():
		texts.append(
			(
				"%s: %s. Trata com %s."
				% [Injury.display_name(kind), Injury.effect_text(kind), Injury.treatment_text(kind)]
			)
		)
	return "\n".join(texts)


func _quick_text() -> String:
	if _actions.quick_slots == null:
		return "-"
	var parts := PackedStringArray()
	for slot: int in QuickSlots.COUNT:
		var id := _actions.quick_slots.id_at(slot)
		parts.append("%d %s" % [slot + 1, ItemCatalog.name_of(id) if id != &"" else "-"])
	return " · ".join(parts)


func _supplies_text() -> String:
	return "Água: %d   Comida: %d" % [RestRule.water(_group), RestRule.food(_group)]


# Onde está quem carregava o item largado, em metros.
func _position_of(survivor: Survivor) -> Vector2:
	if is_instance_valid(party):
		var body := party.body_of(survivor)
		if body != null:
			return body.position_m()
	return player.position_m() if is_instance_valid(player) else Vector2.ZERO


func _on_dropped(item: ItemData, count: int, water: int, carrier: Survivor) -> void:
	if is_instance_valid(item_field):
		item_field.drop(item, count, _position_of(carrier), water)


func _on_slot_hovered(backpack: int, slot: int) -> void:
	if not _gate.is_open() or _in_detail or not _mouse_moved():
		return
	if cursor.place(backpack, slot):
		_refresh()


func _mouse_moved() -> bool:
	if _mouse_at_open == Vector2.INF:
		return true
	if get_viewport().get_mouse_position().distance_to(_mouse_at_open) < 1.0:
		return false
	_mouse_at_open = Vector2.INF
	return true


func _on_slot_clicked(backpack: int, slot: int) -> void:
	if not _gate.is_open() or _in_detail:
		return
	cursor.place(backpack, slot)
	_refresh()
	_enter_detail()
