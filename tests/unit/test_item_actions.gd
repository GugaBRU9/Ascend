extends TestCase
## As ações da aba Mochila sobre um item (UI03): usar em alguém, passar para outra
## mochila, pôr num atalho e largar. As que não valem aparecem apagadas, com o motivo.

var _actions: ItemActions
var _list: MenuList
var _you: Survivor
var _caio: Survivor
var _dropped: PackedStringArray


func before_each() -> void:
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_actions = ItemActions.new()
	_actions.group.assign([_you, _caio])
	_actions.quick_slots = QuickSlots.new()
	_list = MenuList.new()
	_dropped = PackedStringArray()
	_actions.dropped.connect(_on_dropped)


func test_medicine_lists_every_action() -> void:
	_you.backpack.add(ItemCatalog.find(&"curativo"), 2)
	_caio.health.damage(30.0)
	_actions.fill(_list, 0, 0)
	assert_eq(
		_ids(), PackedStringArray(["usar_0", "usar_1", "passar_1", "atalho", "largar"]), "as ações"
	)
	assert_false(_list.item_at(0).enabled, "usar em você fica apagado: a vida está cheia")
	assert_eq(_list.item_at(0).label, "Usar em você", "com o nome curto")
	assert_eq(_list.item_at(0).value, "Vida cheia.", "e o motivo ao lado")
	assert_true(_list.item_at(1).enabled, "usar no Caio vale: ele está ferido")
	assert_eq(_list.item_at(1).value, "+25 de vida", "com o que o uso faria")
	assert_eq(_list.value_of(ItemActions.QUICK), "nenhum", "o item ainda não está num atalho")
	assert_eq(_list.selected_id(), &"usar_1", "a marca começa na primeira ação que vale")


func test_supplies_cannot_be_used_or_put_on_a_quick_slot() -> void:
	_you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 2)
	_actions.fill(_list, 0, 0)
	assert_eq(_ids(), PackedStringArray(["passar_1", "largar"]), "água só passa ou é largada")
	_actions.fill(_list, 0, 5)
	assert_eq(_list.size(), 0, "um espaço vazio não tem ações")


func test_using_treats_and_spends_the_item() -> void:
	_caio.injuries.add(Injury.Kind.BURN)
	_you.backpack.add(ItemCatalog.find(&"pomada_queimadura"))
	var text := _actions.run(&"usar_1", 0, 0)
	assert_eq(text, "Caio: queimadura tratada", "o resultado vira um aviso")
	assert_true(_caio.injuries.is_empty(), "o ferimento sai (CP06)")
	assert_true(_you.backpack.is_empty(), "e o item é gasto")
	assert_eq(_actions.run(&"usar_1", 0, 0), "", "sem item no espaço, nada acontece")


func test_passing_moves_the_stack() -> void:
	_you.backpack.add(ItemCatalog.find(&"barra_cereal"), 3)
	assert_eq(_actions.run(&"passar_1", 0, 0), "Barra de cereal com Caio", "o aviso diz com quem")
	assert_eq(_caio.backpack.count_of(&"barra_cereal"), 3, "a pilha vai para a outra mochila")
	assert_true(_you.backpack.is_empty(), "e sai desta")
	_caio.backpack.add(ItemCatalog.find(&"panela"), 11)
	_you.backpack.add(ItemCatalog.find(&"balde"))
	_actions.fill(_list, 0, 0)
	assert_false(_list.item_at(0).enabled, "com a outra mochila cheia, passar fica apagado")
	assert_eq(_list.item_at(0).value, "mochila cheia", "com o motivo")
	assert_eq(_actions.run(&"passar_1", 0, 0), "", "e não faz nada")
	assert_eq(_actions.run(&"passar_0", 0, 0), "", "passar para a própria mochila também não")


func test_quick_slot_walks_with_left_and_right() -> void:
	_you.backpack.add(ItemCatalog.find(&"curativo"))
	_actions.run(ItemActions.QUICK, 0, 0, 1)
	assert_eq(_actions.quick_slots.slot_of(&"curativo"), 0, "para a direita, vai ao atalho 1")
	_actions.fill(_list, 0, 0)
	assert_eq(_list.value_of(ItemActions.QUICK), "1", "e o menu mostra o número")
	_actions.run(ItemActions.QUICK, 0, 0, -1)
	assert_eq(_actions.quick_slots.slot_of(&"curativo"), QuickSlots.NONE, "para a esquerda, sai")
	_caio.backpack.add(ItemCatalog.find(&"curativo"))
	_actions.fill(_list, 1, 0)
	assert_false(_ids().has("atalho"), "itens da mochila de um companheiro não têm atalho")


func test_dropping_empties_the_slot_and_asks_for_a_place_on_the_floor() -> void:
	_caio.backpack.add(ItemCatalog.find(&"panela"), 1, 2)
	assert_eq(_actions.run(ItemActions.DROP, 1, 0), "Panela no chão", "o aviso")
	assert_true(_caio.backpack.is_empty(), "o item sai da mochila")
	assert_eq(_dropped, PackedStringArray(["panela x1 água 2 de Caio"]), "e vai ao chão (SB07)")
	_actions.can_drop = false
	_you.backpack.add(ItemCatalog.find(&"gaze"), 2)
	_actions.fill(_list, 0, 0)
	assert_false(_list.item_at(_list.size() - 1).enabled, "sem onde pôr, largar fica apagado")
	assert_eq(_actions.run(ItemActions.DROP, 0, 0), "", "e não faz nada")
	assert_eq(_you.backpack.count_of(&"gaze"), 2, "o item fica na mochila")


func _ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for index: int in _list.size():
		ids.append(String(_list.item_at(index).id))
	return ids


func _on_dropped(item: ItemData, count: int, water: int, carrier: Survivor) -> void:
	_dropped.append("%s x%d água %d de %s" % [item.id, count, water, carrier.display_name])


func test_eating_heals_a_little_and_a_dish_heals_more() -> void:
	var state := StoryState.new()
	_actions.story = state
	_you.health.damage(20.0)
	_caio.backpack.add(ItemCatalog.find(&"ovo_frito"), 2)
	_actions.fill(_list, 1, 0)
	assert_true(_ids().has("comer"), "um prato pode ser comido")
	assert_false(_ids().has("usar_0"), "mas não é usado em alguém")
	assert_eq(
		_actions.run(ItemActions.EAT, 1, 0),
		"Comi: ovo frito (+20 de vida, aos poucos)",
		"o protagonista come"
	)
	assert_eq(_caio.backpack.count_of(&"ovo_frito"), 1, "uma unidade foi gasta")
	assert_eq(_you.health.current, 80.0, "a comida não cura na hora")
	_you.health.tick(HealthModel.DIGEST_SECONDS / 2.0)
	assert_almost(_you.health.current, 90.0, "cura aos poucos", 0.01)
	_you.health.tick(HealthModel.DIGEST_SECONDS)
	assert_eq(_you.health.current, 100.0, "um prato feito devolve até 25 de vida")
	assert_true(state.has_flag(ItemActions.ATE_FLAG), "a história lembra")
	_you.backpack.add(ItemCatalog.find(&"ovo"))
	_actions.fill(_list, 0, 0)
	assert_false(_ids().has("comer"), "um ovo cru não é comido")
	_you.backpack.clear()
	_you.health.damage(30.0)
	_you.backpack.add(ItemCatalog.find(&"pao"))
	_actions.fill(_list, 0, 0)
	assert_true(_ids().has("comer"), "pão puro dá para comer")
	_actions.run(ItemActions.EAT, 0, 0)
	_you.health.tick(HealthModel.DIGEST_SECONDS)
	assert_eq(_you.health.current, 80.0, "mas devolve menos que um prato (10)")
	var dish := ItemCatalog.find(&"pao_com_manteiga")
	var bread := ItemCatalog.find(&"pao")
	assert_true(dish.food_portions > bread.food_portions, "o prato rende mais no descanso")


func test_scrap_can_be_dismantled_into_a_fragment() -> void:
	_you.backpack.add(ItemCatalog.find(&"radio_quebrado"))
	_actions.fill(_list, 0, 0)
	assert_true(_ids().has("desmontar"), "a sucata pode ser desmontada")
	var text := _actions.run(ItemActions.DISMANTLE, 0, 0)
	assert_true(text.begins_with("Rádio quebrado → Energia I"), "vira fragmento: %s" % text)
	assert_eq(_you.backpack.count_of(&"radio_quebrado"), 0, "o rádio some")
	var group: Array[Survivor] = [_you]
	assert_eq(SocketRunner.available(group).size(), 1, "e o fragmento entra")
