class_name SocketMenu
extends MenuLayer
## A bancada do engaste (CR01 a CR06 e UI03): o núcleo da arma do protagonista e os
## encaixes. Dois níveis (UI05): a fileira de encaixes e, ao confirmar num deles, os
## fragmentos que o grupo carrega (encaixe vazio) ou a opção de tirar (encaixe cheio).
##
## A tela mostra só o núcleo e os encaixes; o efeito de um fragmento aparece quando ele é
## marcado (CR06 e UX05).

enum Level { SLOTS, CHOICE }

const SLOT_PREFIX: String = "encaixe_"
const REMOVE := &"tirar"
const LIST_WIDTH: float = 520.0
const DETAIL_HEIGHT: float = 64.0
const EMPTY: String = "vazio"
const EMPTY_DETAIL: String = "Encaixe vazio. Confirme para escolher um fragmento."
const NO_FRAGMENTS: String = "O grupo não tem fragmentos: derrote infectados ou desmonte itens."
const DISCOVERY_NOTICE: String = "Descoberta: %s"

@export var player: Player
@export var party: Party

var _level: Level = Level.SLOTS
var _slot: int = 0
var _slots: MenuList = MenuList.new()
var _choices: MenuList = MenuList.new()
var _choice_fragments: Dictionary = {}
var _summary: Label
var _effects: Label
var _detail: Label
var _feedback: Label
var _slot_view: MenuListView
var _choice_view: MenuListView
var _hint: Label


func _init() -> void:
	super()
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	column.add_child(MenuStyle.title("Bancada"))
	_summary = MenuStyle.label("")
	column.add_child(_summary)
	_effects = MenuStyle.label("", MenuStyle.HINT_SIZE, Palette.HUD_DIM)
	column.add_child(_effects)
	_slot_view = MenuListView.new(true, LIST_WIDTH)
	_slot_view.bind(_slots)
	_slot_view.activated.connect(_on_slot_clicked)
	column.add_child(_slot_view)
	_choice_view = MenuListView.new(true, LIST_WIDTH)
	_choice_view.bind(_choices)
	_choice_view.activated.connect(_on_choice_clicked)
	column.add_child(_choice_view)
	_detail = MenuStyle.label("", MenuStyle.HINT_SIZE)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(LIST_WIDTH, DETAIL_HEIGHT)
	column.add_child(_detail)
	_feedback = MenuStyle.label("", MenuStyle.TEXT_SIZE, Palette.MENU_ACCENT)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.x = LIST_WIDTH
	column.add_child(_feedback)
	_hint = MenuStyle.hint()
	column.add_child(_hint)
	_slots.changed.connect(_refresh_detail)
	_choices.changed.connect(_refresh_detail)


## 0 na fileira de encaixes e 1 na escolha do que fazer com um encaixe (UI05).
func level() -> int:
	return _level


func slot_list() -> MenuList:
	return _slots


func choice_list() -> MenuList:
	return _choices


func detail_text() -> String:
	return _detail.text


func feedback_text() -> String:
	return _feedback.text


func summary_text() -> String:
	return _summary.text


## Confirma o encaixe `slot` (abre a escolha dele).
func choose_slot(slot: int) -> void:
	if not is_open():
		return
	_slot = clampi(slot, 0, _core().slot_count() - 1)
	_level = Level.CHOICE
	_feedback.text = ""
	_build_choices()


## Confirma uma opção da escolha: um fragmento (pelo `id` do item) ou tirar.
func pick(id: StringName) -> void:
	if _level != Level.CHOICE or not is_open():
		return
	if id == REMOVE:
		_feedback.text = SocketRunner.remove(_core(), _slot, _group())
	elif _choice_fragments.has(id):
		var discovered := PackedStringArray()
		var problem := SocketRunner.insert(
			_core(), _slot, _choice_fragments[id] as Fragment, _group(), Story.state, discovered
		)
		var lines := PackedStringArray([problem]) if not problem.is_empty() else PackedStringArray()
		for text: String in discovered:
			Notices.post(DISCOVERY_NOTICE % text)
			lines.append(DISCOVERY_NOTICE % text)
		_feedback.text = " ".join(lines)
	else:
		return
	_back_to_slots()


## Abre a bancada. Sem protagonista com núcleo na arma, não há onde encaixar: um núcleo
## provisório perderia o fragmento tirado da mochila. Fica fechada, com o motivo no log.
func open_menu() -> bool:
	if not _has_core():
		GameLog.error("engaste", "A bancada não abriu: falta o núcleo da arma.")
		return false
	return super()


func _on_opened() -> void:
	_feedback.text = ""
	_back_to_slots()
	_slots.select_first()


func _read_input() -> void:
	var active := _slots if _level == Level.SLOTS else _choices
	if MenuInput.back():
		if _level == Level.CHOICE:
			_back_to_slots()
		else:
			close_menu()
	elif MenuInput.up():
		active.move(-1)
	elif MenuInput.down():
		active.move(1)
	elif MenuInput.accept():
		if _level == Level.SLOTS:
			_on_slot_clicked(_slots.selected_id())
		else:
			_on_choice_clicked(_choices.selected_id())


func _refresh_hint() -> void:
	_hint.text = MenuInput.hint(InputDevice.is_gamepad())


func _on_slot_clicked(id: StringName) -> void:
	var text := String(id)
	if _level == Level.SLOTS and text.begins_with(SLOT_PREFIX):
		choose_slot(text.substr(SLOT_PREFIX.length()).to_int())


func _on_choice_clicked(id: StringName) -> void:
	var item := _choices.item_at(_choices.selected)
	if item != null and item.id == id and item.enabled:
		pick(id)


func _back_to_slots() -> void:
	_level = Level.SLOTS
	_choices.clear()
	_choice_view.visible = false
	_slot_view.visible = true
	_build_slots()
	_refresh_hint()


# A fileira de encaixes, o resumo do núcleo e o que ele dá a mais. O(s).
func _build_slots() -> void:
	var core := _core()
	var keep := _slots.selected_id()
	_slots.clear()
	for slot: int in core.slot_count():
		var id := StringName(SLOT_PREFIX + str(slot))
		var fragment := core.fragment_at(slot)
		_slots.add(id, "Encaixe %d" % (slot + 1))
		_slots.set_value(id, fragment.display_name() if fragment != null else EMPTY)
	if not _slots.select_id(keep):
		_slots.select(_slot)
	_summary.text = core.summary(_weapon_name())
	var extras := PackedStringArray()
	for combo: int in core.combos():
		extras.append("Combinação: %s" % FragmentCombo.display_name(combo))
	if core.resonance() != EvolutionType.NONE:
		extras.append("Ressonância de %s" % EvolutionType.display_name(core.resonance()))
	_effects.text = "   ".join(extras) if not extras.is_empty() else "Sem combinações."
	_refresh_detail()


# As opções de um encaixe: tirar o que está nele, ou os fragmentos que cabem. Os que não
# cabem aparecem apagados, com o motivo (UX04). O(g·n).
func _build_choices() -> void:
	var core := _core()
	_choices.clear()
	_choice_fragments.clear()
	_slot_view.visible = false
	_choice_view.visible = true
	if core.fragment_at(_slot) != null:
		_choices.add(REMOVE, "Tirar o fragmento")
		_choices.set_value(REMOVE, SocketRunner.removal_preview(core, _slot))
	else:
		var group := _group()
		for fragment: Fragment in SocketRunner.available(group):
			var id := fragment.item_id()
			var problem := core.check_insert(_slot, fragment)
			_choices.add(id, fragment.display_name(), &"", problem.is_empty())
			_choices.set_value(id, "x%d" % SocketRunner.count_in(group, fragment))
			_choice_fragments[id] = fragment
	_choices.select_first()
	_refresh_detail()
	_refresh_hint()


# O detalhe do que está marcado (UX05): o efeito do fragmento, das combinações ou o
# motivo de um fragmento não caber.
func _refresh_detail() -> void:
	if _detail == null:
		return
	var core := _core()
	if _level == Level.SLOTS:
		var fragment := core.fragment_at(_slots.selected)
		_detail.text = fragment.describe() if fragment != null else EMPTY_DETAIL
		return
	var id := _choices.selected_id()
	if id == REMOVE:
		var current := core.fragment_at(_slot)
		_detail.text = "Tirar custa um nível de poder (CR04). %s" % current.describe()
	elif _choice_fragments.has(id):
		var fragment := _choice_fragments[id] as Fragment
		var problem := core.check_insert(_slot, fragment)
		_detail.text = problem + (" " if not problem.is_empty() else "") + fragment.describe()
	else:
		_detail.text = NO_FRAGMENTS


# Só é chamada com a tela aberta, e ela só abre com um núcleo (`open_menu`).
func _core() -> FragmentCore:
	return player.survivor.weapon_core


func _has_core() -> bool:
	return (
		is_instance_valid(player)
		and player.survivor != null
		and player.survivor.weapon_core != null
	)


func _weapon_name() -> String:
	return player.weapon.display_name if is_instance_valid(player) else "Arma"


func _group() -> Array[Survivor]:
	if is_instance_valid(party):
		return party.survivors()
	if is_instance_valid(player) and player.survivor != null:
		return [player.survivor]
	return []
