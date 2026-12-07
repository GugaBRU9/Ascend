extends TestCase
## SB06 e SB09: a mochila tem 12 espaços, itens iguais empilham até 5 por espaço, e a água
## fica em garrafas, que somem ao serem gastas, e em recipientes, que podem ser enchidos.

var _backpack: Backpack
var _changes: int


func before_each() -> void:
	_backpack = Backpack.new()
	_changes = 0
	_backpack.changed.connect(_on_changed)


func test_equal_items_stack_up_to_five_per_slot() -> void:
	var gauze := _item(&"gaze")
	assert_eq(_backpack.add(gauze, 7), 7, "sete unidades cabem")
	assert_eq(_backpack.used_slots(), 2, "em dois espaços (SB06)")
	assert_eq(_backpack.stack_at(0).count, 5, "o primeiro com 5")
	assert_eq(_backpack.stack_at(1).count, 2, "o segundo com 2")
	assert_eq(_backpack.count_of(&"gaze"), 7, "a contagem soma os espaços")
	assert_eq(_backpack.add(gauze, 2), 2, "mais duas")
	assert_eq(_backpack.used_slots(), 2, "completam a pilha que já existia")
	assert_eq(_backpack.stack_at(1).count, 4, "em vez de abrir outro espaço")
	assert_eq(_changes, 2, "cada entrada avisa uma vez")


func test_twelve_slots_and_the_rest_stays_out() -> void:
	var gauze := _item(&"gaze")
	assert_eq(_backpack.space_for(gauze), 60, "vazia, cabem 12 espaços de 5")
	assert_eq(_backpack.add(gauze, 70), 60, "só 60 entram")
	assert_eq(_backpack.used_slots(), Backpack.SLOTS, "os 12 espaços ficam ocupados")
	assert_eq(_backpack.add(_item(&"atadura"), 1), 0, "cheia, nada mais entra")
	assert_eq(_backpack.space_for(gauze), 0, "nem do mesmo item")
	assert_eq(_changes, 1, "e uma entrada recusada não avisa nada")


func test_removing_frees_the_slot() -> void:
	var gauze := _item(&"gaze")
	_backpack.add(gauze, 7)
	assert_eq(_backpack.remove_at(1, 1), 1, "tira uma do segundo espaço")
	assert_eq(_backpack.remove_at(1, 5), 1, "e só há mais uma lá")
	assert_true(_backpack.stack_at(1) == null, "o espaço fica vazio")
	assert_eq(_backpack.remove_item(&"gaze", 3), 3, "tirar pelo nome do item também vale")
	assert_eq(_backpack.count_of(&"gaze"), 2, "sobram duas")
	assert_eq(_backpack.remove_item(&"gaze", 9), 2, "e não sai mais do que há")
	assert_true(_backpack.is_empty(), "a mochila fica vazia")
	assert_eq(_backpack.remove_at(0), 0, "tirar de um espaço vazio não faz nada")


func test_giving_moves_what_fits() -> void:
	var gauze := _item(&"gaze")
	var other := Backpack.new()
	_backpack.add(gauze, 4)
	assert_eq(_backpack.give(0, other), 4, "a pilha inteira passa para a outra mochila")
	assert_true(_backpack.is_empty(), "e sai desta")
	assert_eq(other.count_of(&"gaze"), 4, "chegando lá")
	other.add(_item(&"atadura"), 55)
	_backpack.add(gauze, 4)
	assert_eq(_backpack.give(0, other), 1, "com a outra quase cheia, só passa o que cabe")
	assert_eq(_backpack.count_of(&"gaze"), 3, "o resto fica")
	assert_eq(_backpack.give(0, _backpack), 0, "passar para a própria mochila não faz nada")


func test_bottles_are_used_up() -> void:
	_backpack.add(_water(&"garrafa_agua", 1, 5, false), 3)
	assert_eq(_backpack.water(), 3, "três garrafas, três porções (SB09)")
	assert_eq(_backpack.take_water(2), 2, "duas porções saem")
	assert_eq(_backpack.count_of(&"garrafa_agua"), 1, "e as garrafas gastas somem")
	assert_eq(_backpack.take_water(5), 1, "não sai mais água do que há")
	assert_true(_backpack.is_empty(), "sem garrafa, o espaço fica livre")


func test_containers_keep_their_level_and_can_be_refilled() -> void:
	var pan := _water(&"panela", 3, 1, true)
	_backpack.add(pan, 2)
	assert_eq(_backpack.used_slots(), 2, "cada recipiente ocupa um espaço só para ele")
	assert_eq(_backpack.water(), 6, "duas panelas cheias valem 6 porções")
	assert_eq(_backpack.take_water(4), 4, "gastar 4 porções")
	assert_eq(_backpack.stack_at(0).water_left, 0, "esvazia a primeira")
	assert_eq(_backpack.stack_at(1).water_left, 2, "e deixa 2 na segunda")
	assert_eq(_backpack.used_slots(), 2, "a panela vazia continua na mochila")
	assert_eq(_backpack.stack_at(0).label(), "panela (0 de 3)", "com a água que resta no nome")
	assert_eq(_backpack.refill(), 4, "encher devolve as 4 porções")
	assert_eq(_backpack.water(), 6, "e as duas ficam cheias")
	assert_eq(_backpack.refill(), 0, "cheias, não há o que encher")
	_backpack.add(pan, 1, 1)
	assert_eq(_backpack.stack_at(2).water_left, 1, "um recipiente pode chegar pela metade")


func test_refill_respects_a_limit() -> void:
	var pan := _water(&"panela", 3, 1, true)
	_backpack.add(pan, 2, 0)
	assert_eq(_backpack.refill(4), 4, "com limite de 4 porções, entram só 4")
	assert_eq(_backpack.stack_at(0).water_left, 3, "a primeira enche")
	assert_eq(_backpack.stack_at(1).water_left, 1, "a segunda fica com o resto")
	assert_eq(_backpack.refill(0), 0, "limite zero não enche nada")
	assert_eq(_backpack.refill(-1), 2, "negativo: sem limite")


func test_food_is_counted_and_spent() -> void:
	var bar := _item(&"barra_cereal")
	bar.food_portions = 1
	_backpack.add(bar, 4)
	_backpack.add(_item(&"gaze"), 2)
	assert_eq(_backpack.food(), 4, "quatro barras, quatro porções")
	assert_eq(_backpack.water(), 0, "e nenhuma água")
	assert_eq(_backpack.take_food(3), 3, "três porções saem")
	assert_eq(_backpack.count_of(&"barra_cereal"), 1, "sobra uma barra")
	assert_eq(_backpack.count_of(&"gaze"), 2, "e o que não é comida fica como estava")


func test_save_round_trip_keeps_each_slot() -> void:
	var gauze := ItemCatalog.find(&"gaze")
	var bucket := ItemCatalog.find(&"balde")
	_backpack.add(gauze, 3)
	_backpack.add(bucket, 1, 2)
	_backpack.remove_at(0, 3)
	var saved := _backpack.to_list()
	assert_eq(saved.size(), Backpack.SLOTS, "uma entrada por espaço")
	assert_eq(saved[0], null, "o espaço vazio fica vazio")
	var copy := Backpack.new()
	var problems := PackedStringArray()
	copy.restore(saved, problems)
	assert_true(problems.is_empty(), "sem problemas")
	assert_eq(copy.stack_at(0), null, "o espaço 1 segue vazio")
	assert_eq(copy.stack_at(1).item.id, &"balde", "o balde no espaço 2")
	assert_eq(copy.stack_at(1).water_left, 2, "com a água que tinha")


func test_bad_saved_slots_are_left_out() -> void:
	var problems := PackedStringArray()
	(
		_backpack
		. restore(
			[
				{"item": "gaze", "count": 2},
				{"item": "nao_existe", "count": 1},
				{"item": "gaze", "count": 99},
				"lixo",
				{"item": "balde", "count": 1, "water": 50},
			],
			problems
		)
	)
	assert_eq(_backpack.stack_at(0).count, 2, "a pilha boa entra")
	assert_eq(_backpack.stack_at(1), null, "item desconhecido fica de fora")
	assert_eq(_backpack.stack_at(2), null, "quantidade acima da pilha também")
	assert_eq(_backpack.stack_at(3), null, "e o que não é uma pilha")
	assert_eq(_backpack.stack_at(4).water_left, 0, "água fora da faixa vira 0")
	assert_eq(problems.size(), 4, "cada problema é apontado")
	_backpack.restore("nada", problems)
	assert_true(_backpack.is_empty(), "sem lista, a mochila fica vazia")


func _item(id: StringName) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = String(id)
	return item


func _water(id: StringName, portions: int, stack: int, refillable: bool) -> ItemData:
	var item := _item(id)
	item.water_portions = portions
	item.max_stack = stack
	item.refillable = refillable
	return item


# Ligado a um método, e não a uma lambda: a lambda prenderia este teste no objeto que ele
# guarda (um ciclo de referências que só some quando o jogo fecha).
func _on_changed() -> void:
	_changes += 1
