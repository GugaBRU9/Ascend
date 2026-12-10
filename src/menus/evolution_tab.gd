class_name EvolutionTab
extends VBoxContainer
## A aba Evolução do menu Personagem (UI03): nível e estágio, os 9 tipos com os pontos e
## as habilidades, com as equipadas (RF12). Dois níveis (UI05): a lista e, ao confirmar
## uma linha, as ações dela: investir ou tirar um ponto; usar a habilidade com Q ou F.
##
## Tirar ponto (RF05.1) só vale com `respec_allowed`, ligado por quem abre a aba num ponto
## de descanso; fora dele a ação aparece apagada, com o motivo ao lado.

signal level_changed

enum Level { LIST, ACTIONS }

const TYPE_PREFIX: String = "tipo_"
const ABILITY_PREFIX: String = "hab_"
const SECTION := &"secao_habilidades"
const INVEST := &"investir"
const REFUND := &"tirar_ponto"
const EQUIP_PREFIX: String = "usar_"
const UNEQUIP := &"tirar_do_atalho"
const LIST_WIDTH: float = 640.0
const LIST_HEIGHT: float = 232.0
const DETAIL_HEIGHT: float = 44.0
const ONLY_AT_REST: String = "só num ponto de descanso"
const UNLOCKED_NOTICE: String = "Habilidade liberada: %s"

## Ligado enquanto a aba foi aberta num ponto de descanso (SB11).
var respec_allowed: bool = false
var player: Player

var _level: Level = Level.LIST
var _list: MenuList = MenuList.new()
var _actions: MenuList = MenuList.new()
var _row: StringName = &""
var _header: Label
var _detail: Label
var _feedback: Label
var _scroll: ScrollContainer
var _view: MenuListView
var _actions_view: MenuListView


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_header = MenuStyle.label("")
	add_child(_header)
	_detail = MenuStyle.label("", MenuStyle.HINT_SIZE)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(LIST_WIDTH, DETAIL_HEIGHT)
	add_child(_detail)
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.x = LIST_WIDTH
	add_child(_feedback)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(LIST_WIDTH + 12.0, LIST_HEIGHT)
	add_child(_scroll)
	_view = MenuListView.new(true, LIST_WIDTH)
	_view.bind(_list)
	_view.activated.connect(confirm)
	_scroll.add_child(_view)
	_actions_view = MenuListView.new(true, LIST_WIDTH)
	_actions_view.bind(_actions)
	_actions_view.activated.connect(confirm)
	_actions_view.visible = false
	add_child(_actions_view)
	_list.changed.connect(_on_list_changed)


## Monta a aba com a evolução de agora e volta à lista.
func open() -> void:
	_feedback.text = ""
	_back_to_list()
	_list.select_first()


## Lê os botões. Devolve verdadeiro quando Voltar foi usado aqui, para sair das ações; da
## lista, quem fecha é o menu.
func read_input() -> bool:
	var active := _list if _level == Level.LIST else _actions
	if MenuInput.back() and _level == Level.ACTIONS:
		_back_to_list()
		return true
	if MenuInput.up():
		active.move(-1)
	elif MenuInput.down():
		active.move(1)
	elif MenuInput.accept():
		confirm(active.selected_id())
	return false


## 0 na lista, 1 nas ações de uma linha.
func level() -> int:
	return _level


func list() -> MenuList:
	return _list


func action_list() -> MenuList:
	return _actions


func header_text() -> String:
	return _header.text


func detail_text() -> String:
	return _detail.text


func feedback_text() -> String:
	return _feedback.text


## Rodapé com os botões desta aba no dispositivo em uso (UI08).
func hint(gamepad: bool) -> String:
	var accept := "A" if gamepad else "Enter"
	return "[%s] %s" % [accept, "confirmar" if _level == Level.ACTIONS else "escolher"]


## O conteúdo da aba em linhas de texto, para os testes.
func lines() -> PackedStringArray:
	var result := PackedStringArray([_header.text])
	for index: int in _list.size():
		var item := _list.item_at(index)
		if item.enabled:
			result.append("%s: %s" % [item.label, item.value])
	return result


## Confirma a linha `id`: na lista, abre as ações dela; nas ações, faz a ação.
func confirm(id: StringName) -> void:
	if not _has_state():
		return
	if _level == Level.LIST:
		if String(id).begins_with(TYPE_PREFIX) or String(id).begins_with(ABILITY_PREFIX):
			_row = id
			_open_actions()
		return
	var item := _actions.item_at(_actions.selected)
	if item == null or item.id != id or not item.enabled:
		return
	_feedback.text = _run(id)
	_rebuild_list()
	_build_actions()


func _run(id: StringName) -> String:
	var state := player.evolution
	var kind := _row_type()
	var ability := _row_ability()
	if id == INVEST:
		var problem := state.invest(kind)
		if problem.is_empty() and ability != null and _just_unlocked(ability):
			Notices.post(UNLOCKED_NOTICE % ability.display_name)
		return problem if not problem.is_empty() else _points_text(kind)
	if id == REFUND and respec_allowed:
		var cost := state.refund_cost()
		var problem := state.refund(kind)
		return (
			problem
			if not problem.is_empty()
			else "%s (−%d de experiência)" % [_points_text(kind), cost]
		)
	if id == UNEQUIP and ability != null:
		state.unequip(state.slot_of(ability.id))
		return "%s fora do atalho." % ability.display_name
	if String(id).begins_with(EQUIP_PREFIX) and ability != null:
		var slot := String(id).substr(EQUIP_PREFIX.length()).to_int()
		var problem := state.equip(slot, ability.id)
		return (
			problem
			if not problem.is_empty()
			else "%s com %s." % [ability.display_name, _slot_key(slot)]
		)
	return ""


func _back_to_list() -> void:
	_level = Level.LIST
	_actions.clear()
	_actions_view.visible = false
	_scroll.visible = true
	_rebuild_list()
	level_changed.emit()


func _open_actions() -> void:
	_level = Level.ACTIONS
	_feedback.text = ""
	_scroll.visible = false
	_actions_view.visible = true
	_build_actions()
	_actions.select_first()
	level_changed.emit()


# Os 9 tipos, uma linha de seção e as habilidades. Mantém a marca na mesma linha. O(9 + 6).
func _rebuild_list() -> void:
	if not _has_state():
		_header.text = "Evolução indisponível."
		return
	var state := player.evolution
	var keep := _list.selected_id()
	_list.clear()
	for kind: int in EvolutionType.Kind.size():
		var id := StringName(TYPE_PREFIX + EvolutionType.id_of(kind))
		_list.add(id, EvolutionType.display_name(kind))
		_list.set_value(id, _points_text(kind).get_slice(": ", 1))
	_list.add(SECTION, "Habilidades (até 2 em uso)", &"", false)
	for ability: AbilityData in AbilityCatalog.all():
		var id := StringName(ABILITY_PREFIX + String(ability.id))
		_list.add(id, ability.display_name)
		_list.set_value(id, _ability_value(ability))
	if not _list.select_id(keep):
		_list.select_first()
	_header.text = EvolutionText.header(state)
	_refresh_detail()


func _build_actions() -> void:
	var state := player.evolution
	var keep := _actions.selected_id()
	_actions.clear()
	var ability := _row_ability()
	if String(_row).begins_with(TYPE_PREFIX):
		var kind := _row_type()
		_actions.add(INVEST, "Investir 1 ponto", &"", state.unspent() > 0)
		_actions.set_value(INVEST, "sobram %d" % state.unspent())
		var can_refund := respec_allowed and state.points_in(kind) > 0
		_actions.add(REFUND, "Tirar 1 ponto", &"", can_refund)
		var cost_text := "custa %d de experiência" % state.refund_cost()
		_actions.set_value(REFUND, cost_text if respec_allowed else ONLY_AT_REST)
	elif ability != null:
		var unlocked := state.is_unlocked(ability)
		for slot: int in EvolutionState.SLOT_COUNT:
			var id := StringName(EQUIP_PREFIX + str(slot))
			_actions.add(id, "Usar com %s" % _slot_key(slot), &"", unlocked)
			_actions.set_value(id, "em uso" if state.equipped(slot) == ability.id else "")
		_actions.add(UNEQUIP, "Tirar do atalho", &"", state.slot_of(ability.id) >= 0)
	if not _actions.select_id(keep):
		_actions.select_first()
	_refresh_detail()


func _refresh_detail() -> void:
	if not _has_state():
		return
	var id := _row if _level == Level.ACTIONS else _list.selected_id()
	var state := player.evolution
	var text := String(id)
	if text.begins_with(TYPE_PREFIX):
		_detail.text = EvolutionText.type_effect(_type_of(id), state)
	elif text.begins_with(ABILITY_PREFIX):
		var ability := AbilityCatalog.find(StringName(text.substr(ABILITY_PREFIX.length())))
		if ability == null:
			_detail.text = ""
			return
		var power := player.evolution_bonuses.ability_power(ability.type())
		_detail.text = (
			"%s Recarga de %s s. %s"
			% [
				ability.describe(power),
				FragmentText.number(ability.cooldown * player.evolution_bonuses.cooldown_scale),
				EvolutionText.ability_status(ability, state),
			]
		)
	else:
		_detail.text = ""


func _on_list_changed() -> void:
	var index := _list.selected
	if index >= 0 and index < _view.get_child_count():
		_scroll.ensure_control_visible.call_deferred(_view.get_child(index) as Control)
	if _level == Level.LIST:
		_refresh_detail()


func _ability_value(ability: AbilityData) -> String:
	var state := player.evolution
	var slot := state.slot_of(ability.id)
	if slot >= 0:
		return "em uso com %s" % _slot_key(slot)
	if state.is_unlocked(ability):
		return "liberada"
	return (
		"%d em %s"
		% [state.tuning.ability_unlock_points, EvolutionType.display_name(ability.type())]
	)


func _points_text(kind: int) -> String:
	var points := player.evolution.points_in(kind)
	return (
		"%s: %d %s"
		% [EvolutionType.display_name(kind), points, "ponto" if points == 1 else "pontos"]
	)


func _just_unlocked(ability: AbilityData) -> bool:
	var state := player.evolution
	return state.points_in(ability.type()) == state.tuning.ability_unlock_points


func _slot_key(slot: int) -> String:
	var action := InputScheme.ABILITY_1 if slot == 0 else InputScheme.ABILITY_2
	return InputPrompts.label(action, InputDevice.is_gamepad())


# O tipo da linha aberta: a do tipo, ou o tipo da habilidade.
func _row_type() -> int:
	var text := String(_row)
	if text.begins_with(TYPE_PREFIX):
		return _type_of(_row)
	var ability := _row_ability()
	return ability.type() if ability != null else EvolutionType.NONE


func _row_ability() -> AbilityData:
	var text := String(_row)
	if text.begins_with(ABILITY_PREFIX):
		return AbilityCatalog.find(StringName(text.substr(ABILITY_PREFIX.length())))
	return AbilityCatalog.for_type(_type_of(_row))


func _type_of(id: StringName) -> int:
	return EvolutionType.from_id(String(id).substr(TYPE_PREFIX.length()))


func _has_state() -> bool:
	return is_instance_valid(player) and player.evolution != null
