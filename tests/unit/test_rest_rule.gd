extends TestCase
## SB08 e SB09: cada descanso gasta 1 água e 1 comida por pessoa; sem elas, a vida não
## volta. A água é contada em porções, somando as mochilas do grupo.

var _group: Array[Survivor]
var _you: Survivor
var _caio: Survivor


func before_each() -> void:
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_group = [_you, _caio]


func test_supplies_add_up_across_backpacks() -> void:
	_you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 2)
	_caio.backpack.add(ItemCatalog.find(&"panela"))
	_caio.backpack.add(ItemCatalog.find(&"barra_cereal"), 3)
	assert_eq(RestRule.water(_group), 5, "2 garrafas e 1 panela cheia: 5 porções (SB09)")
	assert_eq(RestRule.food(_group), 3, "3 barras: 3 porções")


func test_home_stores_count_and_are_spent_first() -> void:
	var sink := Backpack.new()
	sink.add(ItemCatalog.find(&"agua_da_pia"))
	var fridge := Backpack.new()
	fridge.add(ItemCatalog.find(&"pao"), 1)
	_you.backpack.add(ItemCatalog.find(&"barra_cereal"), 2)
	var stores: Array[Backpack] = [sink, fridge]
	assert_eq(RestRule.stored(stores), Vector2i(3, 1), "a pia cheia: 3 de água; o pão: 1")
	var result := RestRule.rest(_group, stores)
	assert_true(result.supplied, "com o que está guardado em casa, o descanso vale")
	assert_eq(sink.water(), 1, "a água sai primeiro da pia")
	assert_eq(fridge.food(), 0, "a comida, primeiro da geladeira")
	assert_eq(_you.backpack.food(), 1, "e o resto, das mochilas")
	assert_true(RestRule.rest(_group, []).water_missing > 0, "sem a pia, falta água")


func test_rest_spends_one_of_each_per_person_and_heals() -> void:
	_you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 3)
	_you.backpack.add(ItemCatalog.find(&"barra_cereal"), 3)
	_you.health.damage(50.0)
	_caio.health.damage(30.0)
	_you.injuries.add(Injury.Kind.CUT)
	var result := RestRule.rest(_group)
	assert_true(result.supplied, "com água e comida para os dois, o descanso vale")
	assert_eq(result.water_used, 2, "gasta 1 água por pessoa (SB08)")
	assert_eq(result.food_used, 2, "e 1 comida por pessoa")
	assert_almost(result.healed, 80.0, "a vida recuperada é somada")
	assert_almost(_you.health.current, 100.0, "a vida do protagonista volta")
	assert_almost(_caio.health.current, 90.0, "e a do companheiro")
	assert_eq(RestRule.water(_group), 1, "sobra 1 água")
	assert_eq(RestRule.food(_group), 1, "e 1 comida")
	assert_true(
		_you.injuries.has(Injury.Kind.CUT), "o ferimento continua: só o item o trata (SB05)"
	)
	assert_eq(RestRule.summary(result), "Descanso: -2 água, -2 comida", "com o aviso do que gastou")


func test_without_enough_for_everyone_nothing_is_spent() -> void:
	_you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 2)
	_you.backpack.add(ItemCatalog.find(&"barra_cereal"), 1)
	_you.health.damage(50.0)
	var result := RestRule.rest(_group)
	assert_false(result.supplied, "com comida só para um, o descanso não recupera a vida (SB08)")
	assert_eq(result.food_missing, 1, "falta 1 comida")
	assert_eq(result.water_missing, 0, "a água bastava")
	assert_almost(_you.health.current, 50.0, "a vida fica como estava")
	assert_eq(RestRule.water(_group), 2, "e nada é gasto")
	assert_eq(RestRule.food(_group), 1, "nem a comida")
	assert_eq(
		RestRule.summary(result), "Sem descanso: falta 1 de comida", "o aviso diz o que falta"
	)


func test_someone_down_is_not_raised_by_resting() -> void:
	_you.backpack.add(ItemCatalog.find(&"garrafa_agua"), 2)
	_you.backpack.add(ItemCatalog.find(&"barra_cereal"), 2)
	_caio.health.damage(90.0)
	var result := RestRule.rest(_group)
	assert_true(result.supplied, "o descanso vale")
	assert_true(_caio.is_down(), "mas quem caiu precisa ser levantado antes (CB08)")


func test_taps_fill_every_container() -> void:
	_you.backpack.add(ItemCatalog.find(&"balde"), 1, 0)
	_caio.backpack.add(ItemCatalog.find(&"panela"), 1, 1)
	_caio.backpack.add(ItemCatalog.find(&"garrafa_agua"), 1)
	assert_eq(RestRule.water(_group), 2, "balde vazio, panela com 1 e uma garrafa")
	assert_eq(RestRule.refill(_group), 8, "encher põe 6 no balde e 2 na panela")
	assert_eq(RestRule.water(_group), 10, "e o grupo passa a ter 10 porções")


func test_refill_shares_a_limited_source() -> void:
	_you.backpack.add(ItemCatalog.find(&"panela"), 1, 0)
	_caio.backpack.add(ItemCatalog.find(&"panela"), 1, 0)
	assert_eq(RestRule.refill(_group, 4), 4, "uma fonte com 4 porções enche só 4 (SB09)")
	assert_eq(RestRule.water(_group), 4, "repartidas entre as mochilas")
	assert_eq(RestRule.refill(_group), 2, "sem limite, enche o que falta")
