class_name CharacterMenu
extends MenuLayer
## Menu Personagem (UI03): 4 abas, Mochila, Evolução, Mapa e Diário. Abre com Tab ou
## Select na última aba usada (UI07); M abre direto no Mapa. Q e E, ou LB e RB, trocam de
## aba.
##
## A Mochila mostra as mochilas do grupo e deixa usar, passar e largar itens (SB06). A
## Evolução mostra o nível, os 9 tipos e as habilidades (RF12). O Mapa e o Diário mostram
## só o que o jogo já tem; o mapa entra na etapa 10.

enum Tab { BACKPACK, EVOLUTION, MAP, JOURNAL }

const TAB_IDS: Array[StringName] = [&"mochila", &"evolucao", &"mapa", &"diario"]
const TAB_NAMES: Array[String] = ["Mochila", "Evolução", "Mapa", "Diário"]
const TAB_ICONS: Array[StringName] = [
	MenuIcons.BACKPACK, MenuIcons.EVOLUTION, MenuIcons.MAP, MenuIcons.JOURNAL
]
const TAB_WIDTH: float = 170.0
const CONTENT_SIZE := Vector2(860.0, 340.0)
const NOT_YET: String = "ainda não disponível nesta versão"
const NO_OBJECTIVE: String = "Sem objetivo no momento."
## Quantas descobertas a aba Diário mostra, das mais recentes.
const CATALOG_LINES: int = 6

## A última aba usada, guardada entre uma abertura e outra e entre cenas (UI07).
static var last_tab: Tab = Tab.BACKPACK

@export var player: Player
@export var party: Party
## Onde os itens largados pela Mochila vão parar (SB07).
@export var item_field: ItemField

## Ligado por quem abre o menu num ponto de descanso: deixa tirar pontos (RF05.1). Volta a
## falso quando o menu fecha.
var respec_allowed: bool = false

var _tabs: MenuList = MenuList.new()
var _content: VBoxContainer
var _backpack: BackpackTab = BackpackTab.new()
var _evolution: EvolutionTab = EvolutionTab.new()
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
	_backpack.visible = false
	_backpack.level_changed.connect(_refresh_hint)
	_content.add_child(_backpack)
	_evolution.visible = false
	_evolution.level_changed.connect(_refresh_hint)
	_content.add_child(_evolution)
	closed.connect(_on_closed)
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


## A aba Mochila, para quem precisa da marca e das ações dela.
func backpack_tab() -> BackpackTab:
	return _backpack


func evolution_tab() -> EvolutionTab:
	return _evolution


## 1 numa aba e 2 no detalhe de um item da Mochila: nunca mais que dois níveis (UI05).
func level() -> int:
	match last_tab:
		Tab.BACKPACK:
			return 1 + _backpack.level()
		Tab.EVOLUTION:
			return 1 + _evolution.level()
	return 1


func _on_opened() -> void:
	_show_tab(last_tab)


func _read_input() -> void:
	if last_tab == Tab.BACKPACK and _backpack.read_input():
		return
	if last_tab == Tab.EVOLUTION and _evolution.read_input():
		return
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
	var parts := PackedStringArray()
	if last_tab == Tab.BACKPACK:
		parts.append(_backpack.hint(gamepad))
	elif last_tab == Tab.EVOLUTION:
		parts.append(_evolution.hint(gamepad))
	parts.append("[%s / %s] trocar de aba" % [previous, next])
	parts.append("[%s] voltar" % ("B" if gamepad else "Esc"))
	_hint.text = "   ".join(parts)


func _on_tab_clicked(id: StringName) -> void:
	_show_tab(TAB_IDS.find(id))


# Mostra a aba: a Mochila e a Evolução têm tela própria; as outras são linhas de texto.
# O(n), com n linhas (menos de 10).
func _show_tab(tab: int) -> void:
	last_tab = clampi(tab, 0, TAB_IDS.size() - 1) as Tab
	_tabs.select(last_tab)
	for child: Node in _content.get_children():
		if child != _backpack and child != _evolution:
			_content.remove_child(child)
			child.queue_free()
	_backpack.visible = last_tab == Tab.BACKPACK
	_evolution.visible = last_tab == Tab.EVOLUTION
	if last_tab == Tab.BACKPACK:
		_backpack.player = player
		_backpack.party = party
		_backpack.item_field = item_field
		_backpack.open()
		_lines = PackedStringArray([TAB_NAMES[last_tab]])
		_lines.append_array(_backpack.lines())
	elif last_tab == Tab.EVOLUTION:
		_evolution.player = player
		_evolution.respec_allowed = respec_allowed
		_evolution.open()
		_lines = PackedStringArray([TAB_NAMES[last_tab]])
		_lines.append_array(_evolution.lines())
	else:
		_lines = _tab_text(last_tab)
		for index: int in _lines.size():
			var heading := index == 0
			var size := MenuStyle.TITLE_SIZE if heading else MenuStyle.TEXT_SIZE
			_content.add_child(MenuStyle.label(_lines[index], size))
	_refresh_hint()


func _tab_text(tab: Tab) -> PackedStringArray:
	var lines := PackedStringArray([TAB_NAMES[tab]])
	match tab:
		Tab.MAP:
			lines.append(_objective_line())
			lines.append("Regiões e pontos de descanso: %s." % NOT_YET)
		Tab.JOURNAL:
			lines.append(_objective_line())
			lines.append("Pessoas: %s" % _people())
			lines.append("Missões: %s." % NOT_YET)
			lines.append_array(_catalog_lines())
	return lines


# O catálogo de descobertas do crafting (CR10): o que já deu certo, com a estação e os
# ingredientes. Mostra as últimas, para caber na tela.
func _catalog_lines() -> PackedStringArray:
	var found := Story.state.discoveries()
	if found.is_empty():
		return PackedStringArray(["Catálogo de descobertas: nada ainda."])
	var lines := PackedStringArray(["Catálogo de descobertas (%d):" % found.size()])
	var first := maxi(found.size() - CATALOG_LINES, 0)
	for index: int in range(first, found.size()):
		lines.append("  %s" % found[index])
	return lines


func _on_closed() -> void:
	respec_allowed = false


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
