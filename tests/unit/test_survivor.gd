extends TestCase
## RF11: a ficha de uma pessoa do grupo vai e volta do save; a vida fica dentro da faixa.


func test_save_round_trip() -> void:
	var sheet := Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	sheet.backpack.add(ItemCatalog.find(&"gaze"), 2)
	sheet.injuries.add(Injury.Kind.SCRATCH)
	sheet.health.damage(30.0)
	sheet.weapon_core.insert(0, Fragment.from_item_id(&"frag_fogo_ataque_1"))
	var saved := sheet.to_dict()
	var copy := Survivor.new(&"caio", "Caio", HealthModel.new(90.0))
	var problems := PackedStringArray()
	copy.restore(saved, problems, 1.0)
	var core := Survivor.core_from(saved, problems)
	assert_true(problems.is_empty(), "sem problemas: %s" % ", ".join(problems))
	assert_eq(copy.backpack.count_of(&"gaze"), 2, "a mochila volta")
	assert_true(copy.injuries.has(Injury.Kind.SCRATCH), "os ferimentos voltam")
	assert_almost(copy.health.current, 51.0, "e a vida, depois do arranhão", 0.001)
	assert_eq(core.fragment_at(0).item_id(), &"frag_fogo_ataque_1", "o núcleo também")


func test_health_stays_in_range() -> void:
	var sheet := Survivor.new(&"lia", "Lia", HealthModel.new(80.0))
	var problems := PackedStringArray()
	sheet.restore({"health": 0.0}, problems, 20.0)
	assert_almost(sheet.health.current, 20.0, "abaixo do mínimo, fica no mínimo", 0.001)
	sheet.restore({"health": 5000.0}, problems, 1.0)
	assert_almost(sheet.health.current, 80.0, "acima do máximo, fica no máximo", 0.001)
	problems.clear()
	sheet.restore({"health": "muita"}, problems, 1.0)
	assert_almost(sheet.health.current, 80.0, "inválida, volta cheia", 0.001)
	assert_true(problems.has("vida de Lia inválida; volta cheia"), "com o motivo")
	assert_true(Survivor.core_from({}, problems).fragments().is_empty(), "sem núcleo, vazio")
