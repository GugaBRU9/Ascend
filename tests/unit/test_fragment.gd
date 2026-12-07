extends TestCase
## CR01, CR02 e CR06: o fragmento do engaste. O `id` de item descreve o fragmento inteiro,
## todo fragmento vira um item válido da mochila e todo efeito tem texto.


func test_every_fragment_survives_its_item_id() -> void:
	for kind: EvolutionType.Kind in EvolutionType.KINDS:
		for trigger: Fragment.Trigger in Fragment.TRIGGERS:
			for power: int in range(1, Fragment.MAX_POWER + 1):
				var fragment := Fragment.new(kind, trigger, power)
				var back := Fragment.from_item_id(fragment.item_id())
				assert_true(fragment.equals(back), "%s volta pelo id" % fragment.item_id())
				var item := fragment.item()
				assert_eq(item.validate().size(), 0, "%s é um item válido" % item.id)
				assert_eq(item.category, ItemData.Category.FRAGMENT, "na categoria fragmento")
				assert_true(fragment.item() == item, "o item é montado uma vez só")
				assert_false(fragment.describe().is_empty(), "%s tem efeito" % item.id)


func test_ids_and_names() -> void:
	var fire := Fragment.new(EvolutionType.Kind.FIRE, Fragment.Trigger.ON_HIT, 2)
	assert_eq(fire.item_id(), &"frag_fogo_ataque_2", "o id diz tipo, gatilho e poder")
	assert_eq(fire.display_name(), "Fogo II (ataque)", "o nome é curto")
	assert_eq(fire.energy_cost(), 2, "o poder é a energia que ele gasta (CR02)")
	assert_true(ItemCatalog.find(&"frag_ar_passivo_1") != null, "o catálogo acha fragmentos")
	assert_eq(ItemCatalog.name_of(&"frag_ar_passivo_1"), "Ar I (passivo)", "pelo nome")
	var bad_ids: Array[StringName] = [
		&"frag_fogo_ataque_4",
		&"frag_gelo_ataque_1",
		&"frag_fogo",
		&"ovo",
		&"frag_fogo_ataque_01",
		&"frag_fogo_ataque_+1",
	]
	for bad: StringName in bad_ids:
		assert_true(Fragment.from_item_id(bad) == null, "%s não é fragmento" % bad)
	assert_true(ItemCatalog.find(&"frag_fogo_ataque_0") == null, "nem vira item")


func test_weakening_costs_one_power() -> void:
	var strong := Fragment.new(EvolutionType.Kind.EARTH, Fragment.Trigger.PASSIVE, 3)
	assert_eq(strong.weakened().power, 2, "perde um poder")
	assert_eq(strong.weakened().type, EvolutionType.Kind.EARTH, "e mantém o tipo")
	assert_true(Fragment.new(EvolutionType.Kind.AIR, 0, 1).weakened() == null, "o fraco some")


func test_descriptions_use_the_tuning() -> void:
	var tuning := FragmentTuning.new()
	var passive := Fragment.new(EvolutionType.Kind.STRENGTH, Fragment.Trigger.PASSIVE, 2)
	assert_eq(passive.describe(tuning), "Sempre: +12% de dano.", "passivo, com o número")
	var pulse := Fragment.new(EvolutionType.Kind.VIGOR, Fragment.Trigger.ON_HURT, 1)
	assert_eq(
		pulse.describe(tuning),
		"Ao ser atingido (no máximo a cada 4 s): recupera 5 de vida.",
		"pulso, com o tempo de espera"
	)
	assert_eq(FragmentText.number(2.5), "2,5", "números com vírgula")
	assert_eq(FragmentText.number(3.0), "3", "sem casas à toa")


func test_tuning_file_is_valid() -> void:
	assert_eq(FragmentTuning.shared().validate().size(), 0, "o ajuste do jogo é válido")
	var bad := FragmentTuning.new()
	bad.pulse_radius = 0.0
	bad.max_slow = 1.0
	bad.resonance_scale = 0.5
	assert_eq(bad.validate().size(), 3, "valores fora do lugar são apontados")


func test_types() -> void:
	assert_eq(EvolutionType.KINDS.size(), 9, "9 tipos (RF12)")
	assert_eq(EvolutionType.from_id("agua"), EvolutionType.Kind.WATER, "pelo id")
	assert_eq(EvolutionType.from_id("gelo"), EvolutionType.NONE, "um id desconhecido não vale")
	var glyphs := {}
	for kind: EvolutionType.Kind in EvolutionType.KINDS:
		glyphs[EvolutionType.glyph(kind)] = true
	assert_eq(glyphs.size(), 9, "cada tipo tem letras próprias (RV05)")
