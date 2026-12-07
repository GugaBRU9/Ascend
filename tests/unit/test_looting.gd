extends TestCase
## Cena 9: o que os saqueadores da farmácia levam das mochilas (a escolhida, a mais cheia
## ou só a água).

var _you: Survivor
var _caio: Survivor
var _lia: Survivor


func before_each() -> void:
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_lia = Survivor.new(&"lia", "Lia", HealthModel.new(80.0))


func test_the_fullest_backpack_counts_used_slots() -> void:
	_you.backpack.add(_item(&"gaze"), 5)
	_caio.backpack.add(_item(&"gaze"), 1)
	_caio.backpack.add(_item(&"atadura"), 1)
	var group: Array[Survivor] = [_you, _caio, _lia]
	assert_true(Looting.fullest(group) == _caio, "dois espaços valem mais que uma pilha de cinco")
	_you.backpack.add(_item(&"soro"), 1)
	assert_true(Looting.fullest(group) == _you, "no empate, fica a primeira da lista")
	var nobody: Array[Survivor] = []
	assert_true(Looting.fullest(nobody) == null, "sem ninguém, nenhuma")


func test_taking_a_backpack_empties_it() -> void:
	_lia.backpack.add(_item(&"pomada_queimadura"), 2)
	_lia.backpack.add(_item(&"barra_cereal"), 3)
	assert_eq(Looting.take_all(_lia.backpack), 5, "levam as cinco unidades")
	assert_true(_lia.backpack.is_empty(), "a mochila fica vazia")
	assert_eq(Looting.take_all(null), 0, "sem mochila, nada")


func test_taking_the_water_leaves_the_rest() -> void:
	_you.backpack.add(_item(&"garrafa_agua"), 3)
	_you.backpack.add(_item(&"analgesico"), 1)
	_caio.backpack.add(_item(&"isotonico"), 2)
	var group: Array[Survivor] = [_you, _caio, _lia]
	assert_eq(Looting.take_water(group), 5, "três garrafas e dois isotônicos")
	assert_eq(_you.backpack.water() + _caio.backpack.water(), 0, "o grupo fica sem água")
	assert_eq(_you.backpack.count_of(&"analgesico"), 1, "o remédio fica")


func _item(id: StringName) -> ItemData:
	return ItemCatalog.find(id)
