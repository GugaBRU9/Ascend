class_name CharacterMenu
extends MenuLayer
## Menu Personagem (UI03): 4 abas, Mochila, Evolução, Mapa e Diário. Abre com Tab ou
## Select na última aba usada (UI07); M abre direto no Mapa. Q e E, ou LB e RB, trocam de
## aba.
##
## Por enquanto cada aba mostra só o que o jogo já tem: a arma e o grupo, e o objetivo
## atual. As mochilas entram na etapa 6, a evolução na 8 e o mapa na 10.

enum Tab { BACKPACK, EVOLUTION, MAP, JOURNAL }

const TAB_IDS: Array[StringName] = [&"mochila", &"evolucao", &"mapa", &"diario"]
const TAB_NAMES: Array[String] = ["Mochila", "Evolução", "Mapa", "Diário"]
const TAB_ICONS: Array[StringName] = [
	MenuIcons.BACKPACK, MenuIcons.EVOLUTION, MenuIcons.MAP, MenuIcons.JOURNAL
]
const TAB_WIDTH: float = 170.0
const CONTENT_SIZE := Vector2(720.0, 300.0)
const NOT_YET: String = "ainda não disponível nesta versão"
const NO_OBJECTIVE: String = "Sem objetivo no momento."

## A última aba usada, guardada entre uma abertura e outra e entre cenas (UI07).
static var last_tab: Tab = Tab.BACKPACK

@export var player: Player
@export var party: Party

var _tabs: MenuList = MenuList.new()
var _content: VBoxContainer
var _hint: Label
var _lines: PackedStringArray = PackedStringArray()


func _init() -> void:
	super()
	add_child(MenuStyle.backdrop())
	var column := MenuStyle.centered_panel(self)
	for index: int in TAB_IDS.size():
		_tabs.add(TAB_IDS[index], TAB_NAMES[index], TAB_ICONS[index])
	var bar := MenuListView.new(false, TAB_WIDTH)
	bar.bind(_tabs)
	bar.activated.connect(_on_tab_clicked)
	column.add_child(bar)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = CONTENT_SIZE
	_content.add_theme_constant_override("separation", 6)
	column.add_child(_content)
	_hint = MenuStyle.hint()
	column.add_child(_hint)


## Abre o menu na aba dada ou, sem aba, na última usada.
func open_tab(tab: int = -1) -> bool:
	if tab >= 0 and tab < TAB_IDS.size():
		last_tab = tab as Tab
	return open_menu()


func current_tab() -> Tab:
	return last_tab


## As linhas de texto da aba aberta, para os testes.
func tab_lines() -> PackedStringArray:
	return _lines


func _on_opened() -> void:
	_show_tab(last_tab)


func _read_input() -> void:
	if MenuInput.back():
		close_menu()
	elif MenuInput.tab_previous():
		_show_tab(posmod(last_tab - 1, TAB_IDS.size()))
	elif MenuInput.tab_next():
		_show_tab(posmod(last_tab + 1, TAB_IDS.size()))


func _refresh_hint() -> void:
	var gamepad := InputDevice.is_gamepad()
	var previous := InputPrompts.label(InputScheme.MENU_TAB_PREVIOUS, gamepad)
	var next := InputPrompts.label(InputScheme.MENU_TAB_NEXT, gamepad)
	_hint.text = (
		"[%s / %s] trocar de aba   [%s] voltar" % [previous, next, "B" if gamepad else "Esc"]
	)


func _on_tab_clicked(id: StringName) -> void:
	_show_tab(TAB_IDS.find(id))


# Monta o texto da aba. O(n), com n linhas (menos de 10).
func _show_tab(tab: int) -> void:
	last_tab = clampi(tab, 0, TAB_IDS.size() - 1) as Tab
	_tabs.select(last_tab)
	_lines = _tab_text(last_tab)
	for child: Node in _content.get_children():
		child.queue_free()
	for index: int in _lines.size():
		var heading := index == 0
		var size := MenuStyle.TITLE_SIZE if heading else MenuStyle.TEXT_SIZE
		_content.add_child(MenuStyle.label(_lines[index], size))


func _tab_text(tab: Tab) -> PackedStringArray:
	var lines := PackedStringArray([TAB_NAMES[tab]])
	match tab:
		Tab.BACKPACK:
			lines.append("Arma: %s" % _weapon_name())
			lines.append_array(_group_lines())
			lines.append("Mochilas e itens: %s." % NOT_YET)
		Tab.EVOLUTION:
			lines.append("Nível, tipos e habilidades: %s." % NOT_YET)
		Tab.MAP:
			lines.append(_objective_line())
			lines.append("Regiões e pontos de descanso: %s." % NOT_YET)
		Tab.JOURNAL:
			lines.append(_objective_line())
			lines.append("Pessoas: %s" % _people())
			lines.append("Missões e catálogo de descobertas: %s." % NOT_YET)
	return lines


func _weapon_name() -> String:
	if is_instance_valid(player) and player.weapon != null:
		return player.weapon.display_name
	return "nenhuma"


func _group_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if is_instance_valid(player):
		lines.append("Você: %s" % _health_text(player.health, player.is_dead()))
	if not is_instance_valid(party):
		return lines
	for companion: Companion in party.members():
		lines.append(
			(
				"%s: %s"
				% [
					companion.data.display_name,
					_health_text(companion.brain.health, companion.is_downed())
				]
			)
		)
	return lines


func _health_text(health: HealthModel, down: bool) -> String:
	if down:
		return "no chão"
	return "%d de %d de vida" % [roundi(health.current), roundi(health.max_health())]


func _objective_line() -> String:
	if Story.objective == null:
		return NO_OBJECTIVE
	return "Objetivo: %s" % Story.objective.text


func _people() -> String:
	var names := PackedStringArray()
	if is_instance_valid(party):
		for companion: Companion in party.members():
			names.append(companion.data.display_name)
	return ", ".join(names) if not names.is_empty() else "ninguém ainda"
