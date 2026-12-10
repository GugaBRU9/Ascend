extends TestCase
## SB04, SB05 e CP06: usar um item em alguém do grupo trata um ferimento, com o item
## certo, ou recupera vida.

var _group: Array[Survivor]
var _you: Survivor
var _caio: Survivor


func before_each() -> void:
	_you = Survivor.new(&"protagonista", "Você", HealthModel.new(100.0))
	_caio = Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	_group = [_you, _caio]


func test_back_strain_takes_either_medicine() -> void:
	for id: StringName in [&"analgesico", &"anti_inflamatorio"]:
		_you.injuries.add(Injury.Kind.STRAINED_BACK)
		_you.backpack.add(_item(id))
		var result := ItemUse.apply(_item(id), _you.backpack, _you, _group)
		assert_eq(result.effect, ItemUse.Effect.TREAT, "%s trata as costas" % id)
		assert_true(_you.injuries.is_empty(), "o ferimento sai")
		assert_eq(_you.backpack.count_of(id), 0, "e o remédio é gasto")


func test_a_cut_needs_gauze_and_bandage() -> void:
	_caio.injuries.add(Injury.Kind.CUT)
	_you.backpack.add(_item(&"gaze"))
	var blocked := ItemUse.apply(_item(&"gaze"), _you.backpack, _caio, _group)
	assert_eq(blocked.effect, ItemUse.Effect.NONE, "só com gaze, o corte não é tratado")
	assert_eq(blocked.reason, "Falta atadura.", "e o motivo diz o que falta")
	assert_eq(_you.backpack.count_of(&"gaze"), 1, "nada é gasto")
	assert_true(_caio.injuries.has(Injury.Kind.CUT), "e o corte continua")
	_caio.backpack.add(_item(&"atadura"), 2)
	var plan := ItemUse.plan(_item(&"gaze"), _caio, _group)
	assert_eq(ItemUse.preview(plan), "trata corte", "com a atadura em outra mochila, já vale")
	var result := ItemUse.apply(_item(&"gaze"), _you.backpack, _caio, _group)
	assert_eq(result.effect, ItemUse.Effect.TREAT, "o corte é tratado (CP06)")
	assert_eq(ItemUse.summary(result, _caio), "Caio: corte tratado", "com o aviso certo")
	assert_false(_caio.injuries.has(Injury.Kind.CUT), "o ferimento sai")
	assert_eq(_you.backpack.count_of(&"gaze"), 0, "a gaze é gasta")
	assert_eq(_caio.backpack.count_of(&"atadura"), 1, "e uma atadura também, de onde estava")


func test_a_scratch_needs_saline_and_bandage_in_any_order() -> void:
	_you.injuries.add(Injury.Kind.SCRATCH)
	_you.backpack.add(_item(&"soro"))
	_you.backpack.add(_item(&"atadura"))
	var result := ItemUse.apply(_item(&"atadura"), _you.backpack, _you, _group)
	assert_eq(result.effect, ItemUse.Effect.TREAT, "começar pela atadura também trata o arranhão")
	assert_true(_you.backpack.is_empty(), "os dois itens são gastos")
	assert_almost(_you.health.max_health(), 100.0, "e a vida máxima volta ao normal")


func test_a_burn_takes_the_ointment_and_nothing_else() -> void:
	_caio.injuries.add(Injury.Kind.BURN)
	_you.backpack.add(_item(&"analgesico"))
	_you.backpack.add(_item(&"pomada_queimadura"))
	var wrong := ItemUse.plan(_item(&"analgesico"), _caio, _group)
	assert_eq(wrong.effect, ItemUse.Effect.NONE, "analgésico não trata queimadura")
	assert_eq(wrong.reason, "Nenhum ferimento que isso trate.", "e o motivo é dito")
	var result := ItemUse.apply(_item(&"pomada_queimadura"), _you.backpack, _caio, _group)
	assert_eq(result.effect, ItemUse.Effect.TREAT, "a pomada trata")
	assert_true(_caio.injuries.is_empty(), "e a queimadura sai")


func test_treatable_injuries_count_what_the_backpacks_can_treat() -> void:
	_you.injuries.add(Injury.Kind.STRAINED_BACK)
	_caio.injuries.add(Injury.Kind.SCRATCH)
	assert_eq(ItemUse.treatable_injuries(_group), 0, "sem remédio, nada tem tratamento")
	_caio.backpack.add(_item(&"soro"))
	assert_eq(ItemUse.treatable_injuries(_group), 0, "o arranhão pede soro e atadura")
	_you.backpack.add(_item(&"atadura"))
	assert_eq(ItemUse.treatable_injuries(_group), 1, "juntos, em mochilas diferentes, valem")
	_you.backpack.add(_item(&"anti_inflamatorio"))
	assert_eq(ItemUse.treatable_injuries(_group), 2, "e as costas, com o anti-inflamatório")


func test_healing_item_restores_life_up_to_the_maximum() -> void:
	var bandage := _item(&"curativo")
	_you.backpack.add(bandage, 3)
	var full := ItemUse.apply(bandage, _you.backpack, _you, _group)
	assert_eq(full.effect, ItemUse.Effect.NONE, "com a vida cheia, o curativo não é usado")
	assert_eq(full.reason, "Vida cheia.", "e o motivo é dito")
	_you.health.damage(40.0)
	var first := ItemUse.apply(bandage, _you.backpack, _you, _group)
	assert_eq(first.effect, ItemUse.Effect.HEAL, "ferido, ele recupera vida (SB04)")
	assert_almost(_you.health.current, 85.0, "25 de vida")
	assert_eq(ItemUse.summary(first, _you), "Você: +25 de vida", "com o aviso certo")
	var second := ItemUse.apply(bandage, _you.backpack, _you, _group)
	assert_almost(second.heal, 15.0, "o segundo só recupera o que falta")
	assert_almost(_you.health.current, 100.0, "sem passar da vida máxima")
	assert_eq(_you.backpack.count_of(&"curativo"), 1, "dois foram gastos")


func test_nothing_is_used_on_someone_who_is_down() -> void:
	_caio.health.damage(90.0)
	_you.backpack.add(_item(&"curativo"))
	var result := ItemUse.apply(_item(&"curativo"), _you.backpack, _caio, _group)
	assert_eq(result.effect, ItemUse.Effect.NONE, "quem caiu precisa ser levantado antes (CB08)")
	assert_eq(result.reason, "Levante Caio primeiro.", "e o motivo é dito")
	assert_eq(_you.backpack.count_of(&"curativo"), 1, "o item não é gasto")


func test_water_and_food_are_not_used_by_hand() -> void:
	var result := ItemUse.plan(_item(&"garrafa_agua"), _you, _group)
	assert_eq(result.effect, ItemUse.Effect.NONE, "água não é usada em ninguém")
	assert_eq(result.reason, "Gasto ao descansar.", "ela é gasta no descanso (SB08)")


func test_the_item_must_be_in_the_backpack_it_is_used_from() -> void:
	_you.health.damage(40.0)
	var result := ItemUse.apply(_item(&"curativo"), _you.backpack, _you, _group)
	assert_eq(result.effect, ItemUse.Effect.NONE, "sem o item na mochila, nada acontece")
	assert_almost(_you.health.current, 60.0, "a vida fica como estava")


func _item(id: StringName) -> ItemData:
	return ItemCatalog.find(id)
