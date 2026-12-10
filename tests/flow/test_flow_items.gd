extends FlowCase
## Fluxo da etapa 6: pegar itens do chão para as mochilas do grupo (SB06 e SB07), usar um
## item rápido, se ferir e sentir o efeito (SB05), tratar um companheiro pela aba Mochila
## (CP06) e largar um item no chão. Entrada simulada e física real.

const START := Vector2(10.0, 10.0)
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"

var _player: Player
var _field: EnemyField
var _party: Party
var _caio: Companion
var _items: ItemField
var _hud: GameHud
var _menus: GameMenus


func before_each() -> void:
	_player = spawn_player(START)
	_field = spawn_field(_player)
	_party = spawn_party(_player, _field)
	_caio = _party.add_companion(companion_data(CAIO_PATH), START + Vector2(0.0, 1.8))
	_items = ItemField.new()
	_items.party = _party
	world.add_child(_items)
	_hud = GameHud.new()
	_hud.player = _player
	_hud.enemy_field = _field
	_hud.party = _party
	world.add_child(_hud)
	_menus = GameMenus.new()
	_menus.player = _player
	_menus.party = _party
	_menus.item_field = _items
	world.add_child(_menus)
	CharacterMenu.last_tab = CharacterMenu.Tab.BACKPACK


func test_picking_up_an_item_puts_it_in_the_backpack() -> void:
	_items.place(_item(&"gaze"), 2, START + Vector2(0.8, 0.0))
	await frames(10)
	assert_true(_player.focus != null, "perto do item, aparece a interação (RF14.1)")
	assert_eq(_player.focus.prompt, "Pegar gaze", "com o nome do item")
	await tap(InputScheme.INTERACT)
	await frames(5)
	assert_eq(_player.survivor.backpack.count_of(&"gaze"), 2, "o item vai para a mochila (SB06)")
	assert_eq(_items.pickup_count(), 0, "e sai do chão")
	assert_eq(_hud.notice_texts(), PackedStringArray(["Gaze x2"]), "com um aviso (UI01)")


func test_overflow_goes_to_a_companion_and_then_stays_on_the_floor() -> void:
	_player.survivor.backpack.add(_item(&"panela"), Backpack.SLOTS)
	_items.place(_item(&"gaze"), 2, START + Vector2(0.8, 0.0))
	await frames(10)
	await tap(InputScheme.INTERACT)
	await frames(5)
	assert_eq(_caio.survivor.backpack.count_of(&"gaze"), 2, "sem espaço, o item vai com o Caio")
	assert_true(_hud.notice_texts().has("Gaze x2 (com Caio)"), "e o aviso diz com quem ficou")
	_caio.survivor.backpack.add(_item(&"balde"), Backpack.SLOTS)
	_items.place(_item(&"atadura"), 1, START + Vector2(0.8, 0.0))
	await frames(10)
	await tap(InputScheme.INTERACT)
	await frames(5)
	assert_eq(_items.pickup_count(), 1, "com todas as mochilas cheias, o item fica no chão (SB07)")
	assert_true(_hud.notice_texts().has("Mochilas cheias"), "e o jogo avisa")


func test_quick_item_heals_the_protagonist() -> void:
	_player.survivor.backpack.add(_item(&"curativo"), 2)
	_player.quick_slots.assign(0, &"curativo")
	await frames(5)
	assert_true(_hud.is_quick_shown(), "ao definir um atalho, os itens rápidos aparecem (UI01)")
	assert_eq(_hud.quick_labels()[0], "1 Curativo x2", "com o item e a quantidade")
	await tap(InputScheme.QUICK_1)
	await frames(2)
	assert_eq(_player.survivor.backpack.count_of(&"curativo"), 2, "com a vida cheia, nada é gasto")
	assert_true(_hud.notice_texts().has("Vida cheia."), "e o motivo aparece")
	_player.take_hit(enemy_hit(40.0))
	await frames(30)
	await tap(InputScheme.QUICK_1)
	await frames(2)
	assert_almost(_player.health.current, 85.0, "ferido, o atalho 1 usa o curativo (SB04)")
	assert_eq(_hud.quick_labels()[0], "1 Curativo x1", "e a quantidade cai")
	await tap(InputScheme.QUICK_2)
	await frames(2)
	assert_almost(_player.health.current, 85.0, "um atalho vazio não faz nada")
	await frames(460)
	assert_false(_hud.is_quick_shown(), "fora de combate, os atalhos somem de novo")


func test_an_infected_hit_can_leave_an_injury() -> void:
	_field.injury_scale = 1.0
	var data := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	data.injury_chance = 1.0
	_field.spawn(data, START + Vector2(1.5, 0.0))
	var waited := 0
	while _player.survivor.injuries.is_empty() and waited < 300:
		await frames(1)
		waited += 1
	assert_true(_player.survivor.injuries.has(Injury.Kind.SCRATCH), "o golpe deixa um arranhão")
	assert_almost(_player.health.max_health(), 90.0, "que diminui a vida máxima em 10% (SB05)")
	await frames(3)
	assert_true(
		_hud.notice_texts().has("Você: arranhão (vida máxima 10% menor)"), "o aviso diz o efeito"
	)
	assert_eq(_hud.injuries_text(), "Arranhão", "e o ferimento aparece ao lado da vida")


func test_injuries_slow_the_dodge_and_weaken_the_attack() -> void:
	var strikes: Array[float] = []
	_player.attack_struck.connect(
		func(hit: HitInfo, _hits: int, _charged: bool) -> void: strikes.append(hit.damage)
	)
	_player.survivor.injuries.add(Injury.Kind.STRAINED_BACK)
	_player.survivor.injuries.add(Injury.Kind.CUT)
	aim_with_stick(_player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(20)
	assert_almost(strikes[0], 16.0, "com um corte, o golpe de 20 tira 16 (SB05)")
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	release(InputScheme.MOVE_RIGHT)
	var normal := roundi(_player.tuning.dodge_recharge_time * 60.0)
	await frames(normal + 6)
	assert_eq(
		_player.dodge_charges(),
		_player.tuning.dodge_charges - 1,
		"com as costas distendidas, a carga não volta no tempo normal"
	)
	await frames(roundi(normal * 0.5) + 6)
	assert_eq(_player.dodge_charges(), _player.tuning.dodge_charges, "ela volta 50% mais tarde")


func test_a_burn_slows_the_charged_strike() -> void:
	_player.survivor.injuries.add(Injury.Kind.BURN)
	aim_with_stick(_player, Vector2.RIGHT)
	press(InputScheme.ATTACK)
	await frames(46)
	assert_true(_player.charge_ratio() < 1.0, "no tempo normal, a carga ainda não está pronta")
	await frames(24)
	assert_almost(_player.charge_ratio(), 1.0, "ela fica pronta 50% mais tarde (SB05)")
	release(InputScheme.ATTACK)


func test_companion_injuries_change_how_he_fights_and_follows() -> void:
	_caio.survivor.injuries.add(Injury.Kind.CUT)
	_caio.survivor.injuries.add(Injury.Kind.STRAINED_BACK)
	_caio.survivor.injuries.add(Injury.Kind.BURN)
	assert_almost(_caio.brain.damage_scale, 0.8, "com um corte, o golpe dele enfraquece (CP06)")
	assert_true(_caio.brain.follow_speed_scale < 1.0, "com as costas distendidas, ele anda devagar")
	assert_true(_caio.brain.windup_time_scale > 1.0, "com queimadura, demora mais para bater")
	await frames(10)
	assert_eq(
		_hud.companions_shown(), PackedStringArray(["Caio"]), "ferido, o ícone aparece (UI01)"
	)
	_caio.survivor.injuries.clear()
	assert_almost(_caio.brain.damage_scale, 1.0, "tratado, tudo volta ao normal")
	assert_almost(_caio.brain.follow_speed_scale, 1.0, "inclusive o passo")
	await frames(200)
	assert_eq(_hud.companions_shown().size(), 0, "e o ícone some 3 s depois")


func test_treating_a_companion_from_the_backpack_tab() -> void:
	_caio.survivor.injuries.add(Injury.Kind.CUT)
	_player.survivor.backpack.add(_item(&"gaze"))
	_player.survivor.backpack.add(_item(&"atadura"))
	var character := _menus.character
	await _open_character()
	assert_true(character.is_open(), "Tab abre o Personagem na Mochila")
	assert_eq(character.level(), 1, "na grade das mochilas")
	assert_true(character.tab_lines().has("Você: Gaze"), "a aba lista o que há em cada mochila")
	assert_true(character.tab_lines().has("Caio: Corte"), "e os ferimentos de cada um")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(character.level(), 2, "escolher o item abre o detalhe (UI05 e UX05)")
	var actions := character.backpack_tab().action_list()
	assert_eq(actions.selected_id(), &"usar_1", "a marca cai em usar no Caio, a ação que vale")
	assert_eq(actions.value_of(&"usar_1"), "trata corte", "com o que ela faz")
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(_caio.survivor.injuries.is_empty(), "o corte do Caio é tratado (CP06)")
	assert_true(_player.survivor.backpack.is_empty(), "gaze e atadura são gastas")
	assert_eq(character.level(), 1, "sem o item, a aba volta à grade")
	await _tap_ui(MenuInput.BACK)
	await frames(3)
	assert_false(character.is_open(), "da grade, Voltar fecha o menu")
	assert_false(tree.paused, "e o jogo volta")
	assert_true(_hud.notice_texts().has("Caio: corte tratado"), "com o aviso do que foi feito")


func test_passing_quick_slot_and_dropping_from_the_backpack_tab() -> void:
	_player.survivor.backpack.add(_item(&"curativo"), 2)
	_player.survivor.backpack.add(_item(&"barra_cereal"), 3)
	var character := _menus.character
	var tab := character.backpack_tab()
	await _open_character()
	await _tap_ui(InputScheme.MOVE_RIGHT)
	assert_eq(tab.selected_stack().item.id, &"barra_cereal", "a marca anda pela grade")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(tab.action_list().selected_id(), &"comer", "comida pronta abre em Comer")
	await _tap_ui(MenuInput.BACK)
	assert_eq(character.level(), 1, "Voltar sai do detalhe sem fechar o menu (UX06)")
	assert_true(character.is_open(), "que continua aberto")
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(tab.action_list().select_id(&"passar_1"), "e também pode passar")
	await _tap_ui(MenuInput.ACCEPT)
	assert_eq(_caio.survivor.backpack.count_of(&"barra_cereal"), 3, "as barras passam para o Caio")
	await _tap_ui(InputScheme.MOVE_LEFT)
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(tab.action_list().select_id(ItemActions.QUICK), "o curativo pode ir para um atalho")
	await _tap_ui(&"ui_right")
	assert_eq(_player.quick_slots.slot_of(&"curativo"), 0, "direita põe no atalho 1")
	assert_eq(tab.action_list().value_of(ItemActions.QUICK), "1", "e o menu mostra o número")
	tab.action_list().select_id(ItemActions.DROP)
	await _tap_ui(MenuInput.ACCEPT)
	assert_true(_player.survivor.backpack.is_empty(), "largar tira a pilha da mochila")
	assert_eq(_items.pickup_count(), 1, "e a põe no chão (SB07)")
	await tap(InputScheme.CHARACTER)
	await frames(5)
	assert_false(character.is_open(), "o mesmo botão fecha o menu de qualquer nível")
	var pickup := _items.get_child(0) as ItemPickup
	assert_eq(pickup.count, 2, "os dois curativos ficam no chão")
	assert_true(
		position_m(pickup).distance_to(position_m(_player)) < 1.0, "ao lado de quem os carregava"
	)


func _item(id: StringName) -> ItemData:
	return ItemCatalog.find(id)


# Um toque rápido no botão de Personagem e a espera até o menu ler os botões.
func _open_character() -> void:
	await frames(5)
	await tap(InputScheme.CHARACTER)
	await frames(3)


func _tap_ui(action: StringName) -> void:
	await tap(action)
	await frames(1)
