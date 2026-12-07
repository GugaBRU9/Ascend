extends FlowCase
## Fluxo da etapa 7a: a cozinha da cena 1. A geladeira põe os ingredientes nas mochilas,
## o fogão abre a tela de crafting e pausa (UI03 e UI06), juntar e combinar faz um prato
## que entra no catálogo do Diário (CR05), o balcão recusa o ovo cru com uma fala (CR09)
## e o prato pode ser comido pela aba Mochila. Entrada simulada e física real.

const START := Vector2(10.0, 10.0)
const SPOT := Vector2(0.8, 0.0)

var _player: Player
var _party: Party
var _items: ItemField
var _hud: GameHud
var _menus: GameMenus


func before_each() -> void:
	_player = spawn_player(START)
	var field := spawn_field(_player)
	_party = spawn_party(_player, field)
	_party.add_companion(companion_data(CAIO_PATH), START + Vector2(0.0, 1.8))
	_items = ItemField.new()
	_items.party = _party
	world.add_child(_items)
	_hud = GameHud.new()
	_hud.player = _player
	_hud.enemy_field = field
	_hud.party = _party
	world.add_child(_hud)
	_menus = GameMenus.new()
	_menus.player = _player
	_menus.party = _party
	_menus.item_field = _items
	world.add_child(_menus)


func test_the_fridge_fills_the_backpacks() -> void:
	var fridge := SupplyCache.new()
	fridge.prompt = "Abrir"
	fridge.item_ids = PackedStringArray(["ovo", "manteiga"])
	fridge.counts = PackedInt32Array([2, 1])
	fridge.comment = "Dois ovos e manteiga."
	fridge.item_field = _items
	_place(fridge)
	await frames(10)
	assert_eq(_player.focus, fridge, "perto da geladeira, a interação aparece (RF14.1)")
	await tap(InputScheme.INTERACT)
	await frames(5)
	var backpack := _player.survivor.backpack
	assert_eq(backpack.count_of(&"ovo"), 2, "os ovos vão para a mochila")
	assert_eq(backpack.count_of(&"manteiga"), 1, "a manteiga também")
	assert_true(_hud.notice_texts().has("Ovo x2"), "com o aviso de cada item")
	await frames(30)
	await tap(InputScheme.INTERACT)
	await frames(5)
	assert_eq(backpack.count_of(&"ovo"), 2, "a geladeira só dá uma vez")


func test_the_stove_makes_a_dish_that_goes_to_the_catalog() -> void:
	var backpack := _player.survivor.backpack
	backpack.add(ItemCatalog.find(&"ovo"), 2)
	backpack.add(ItemCatalog.find(&"frigideira"))
	var stove := _station(&"fogao")
	await frames(10)
	assert_eq(_player.focus, stove, "perto do fogão, a interação aparece")
	await tap(InputScheme.INTERACT)
	await frames(3)
	var crafting := _menus.crafting
	assert_true(crafting.is_open(), "Interagir abre a tela do fogão (UI03)")
	assert_true(tree.paused, "e o jogo pausa (UI06)")
	assert_eq(crafting.station_name(), "Fogão", "com o nome da estação")
	assert_eq(crafting.list().selected_id(), CraftingMenu.COMBINE, "a marca começa em Combinar")
	await _tap_ui(&"ui_down")
	assert_eq(crafting.list().selected_id(), &"item_ovo", "abaixo vêm os itens do grupo")
	assert_false(crafting.list().select_id(&"item_curativo"), "remédios ficam de fora")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(crafting.selected_ids(), [&"ovo"] as Array[StringName], "o ovo entra na mistura")
	assert_true(crafting.list().value_of(&"item_ovo").contains("na mistura"), "e aparece marcado")
	crafting.list().select_id(CraftingMenu.COMBINE)
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(backpack.count_of(&"ovo_frito"), 1, "Combinar faz o ovo frito")
	assert_eq(backpack.count_of(&"ovo"), 1, "gastando um ovo")
	assert_eq(backpack.count_of(&"frigideira"), 1, "e não a frigideira")
	assert_true(crafting.feedback_text().contains("Ovo frito"), "a tela diz o que saiu")
	assert_true(crafting.feedback_text().contains(CraftingMenu.NEW_IN_CATALOG), "e que é novo")
	assert_eq(crafting.selected_ids().size(), 0, "e a mistura fica vazia")
	assert_true(Story.state.has_discovery(&"ovo_frito"), "a receita entra no catálogo (CR05)")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(crafting.is_open(), "Voltar fecha a tela")
	assert_false(tree.paused, "e o jogo volta")
	await frames(30)
	assert_true(
		_hud.notice_texts().has("Descoberta: Ovo frito"), "o aviso da descoberta aparece (UI01)"
	)
	CharacterMenu.last_tab = CharacterMenu.Tab.JOURNAL
	await tap(InputScheme.CHARACTER)
	await frames(3)
	assert_eq(_menus.character.current_tab(), CharacterMenu.Tab.JOURNAL, "o Diário abre")
	assert_true(
		_menus.character.tab_lines().has("  Fogão: Ovo → Ovo frito"), "o Diário mostra o catálogo"
	)


func test_the_counter_refuses_a_raw_egg() -> void:
	var backpack := _player.survivor.backpack
	backpack.add(ItemCatalog.find(&"ovo"), 1)
	backpack.add(ItemCatalog.find(&"pao"), 1)
	_station(&"balcao")
	await frames(10)
	await tap(InputScheme.INTERACT)
	await frames(3)
	var crafting := _menus.crafting
	assert_true(crafting.is_open(), "o balcão abre a tela")
	crafting.toggle(&"ovo")
	crafting.toggle(&"pao")
	var outcome := crafting.combine()
	assert_false(outcome.is_made(), "ovo com pão no balcão não dá")
	assert_true(crafting.feedback_text().contains("Ovo cru"), "e o protagonista diz por quê")
	assert_eq(backpack.count_of(&"ovo"), 1, "nada se perde")
	assert_eq(crafting.selected_ids().size(), 2, "e a mistura fica, para trocar um item")


func test_a_dish_is_eaten_from_the_backpack() -> void:
	var backpack := _player.survivor.backpack
	backpack.add(ItemCatalog.find(&"torrada"))
	CharacterMenu.last_tab = CharacterMenu.Tab.BACKPACK
	await frames(5)
	await tap(InputScheme.CHARACTER)
	await frames(3)
	var tab := _menus.character.backpack_tab()
	assert_true(_menus.character.is_open(), "a aba Mochila abre")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(tab.action_list().selected_id(), ItemActions.EAT, "a torrada pode ser comida")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(backpack.count_of(&"torrada"), 0, "comer gasta a torrada")
	assert_true(Story.state.has_flag(ItemActions.ATE_FLAG), "e a história lembra")
	await tap(InputScheme.CHARACTER)
	await frames(30)
	assert_false(_menus.character.is_open(), "o menu fecha")
	assert_true(_hud.notice_texts().has("Comi: torrada"), "e o aviso aparece")


func _station(station_id: StringName) -> CraftStation:
	var station := CraftStation.new()
	station.prompt = "Usar"
	station.station_id = station_id
	station.interacted.connect(func(_by: Player) -> void: _menus.open_crafting(station))
	_place(station)
	return station


func _place(spot: Interactable) -> void:
	spot.position = (START + SPOT) * GameConfig.PX_PER_M
	world.add_child(spot)


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
