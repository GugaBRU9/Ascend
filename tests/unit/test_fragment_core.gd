extends TestCase
## CR01 a CR04: o núcleo de encaixes. A raridade diz encaixes e energia; fragmentos fortes
## gastam mais; vizinhos combinam; todos iguais ressoam; tirar custa um poder.

const FIRE := EvolutionType.Kind.FIRE
const AIR := EvolutionType.Kind.AIR
const PASSIVE := Fragment.Trigger.PASSIVE


func test_rarity_sets_slots_and_energy() -> void:
	var expected := [[3, 5], [4, 7], [5, 9], [6, 12]]
	for rarity: FragmentCore.Rarity in FragmentCore.RARITIES:
		var core := FragmentCore.new(rarity)
		assert_eq(core.slot_count(), expected[rarity][0], "%s: encaixes" % core.rarity_name())
		assert_eq(core.energy_limit(), expected[rarity][1], "%s: energia" % core.rarity_name())


func test_energy_limits_strong_fragments() -> void:
	var core := FragmentCore.new()
	assert_true(core.insert(0, Fragment.new(FIRE, PASSIVE, 3)), "um forte cabe")
	assert_true(core.insert(1, Fragment.new(AIR, PASSIVE, 2)), "e um médio: 5 de 5")
	var weak := Fragment.new(FIRE, PASSIVE, 1)
	assert_eq(
		core.check_insert(2, weak), "Energia insuficiente: precisa de 1, sobra 0.", "o motivo"
	)
	assert_false(core.insert(2, weak), "não cabe mais nada (CR02)")
	assert_eq(core.check_insert(0, weak), FragmentCore.OCCUPIED, "um encaixe cheio recusa")
	assert_eq(core.check_insert(7, weak), FragmentCore.NO_SLOT, "um encaixe que não existe")
	assert_eq(core.energy_used(), 5, "energia usada")


func test_removing_costs_one_power() -> void:
	var core := FragmentCore.new()
	core.insert(0, Fragment.new(FIRE, PASSIVE, 2))
	core.insert(1, Fragment.new(AIR, PASSIVE, 1))
	var back := core.remove(0)
	assert_eq(back.power, 1, "tirar devolve com um poder a menos (CR04)")
	assert_true(core.fragment_at(0) == null, "e o encaixe fica vazio")
	assert_true(core.remove(1) == null, "um fragmento de poder 1 se desfaz")
	assert_true(core.remove(2) == null, "um encaixe vazio não devolve nada")


func test_neighbors_combine() -> void:
	var core := FragmentCore.new(FragmentCore.Rarity.LEGENDARY)
	core.insert(0, Fragment.new(FIRE, PASSIVE, 1))
	core.insert(2, Fragment.new(AIR, PASSIVE, 1))
	assert_eq(core.combos().size(), 0, "com um vazio no meio, não são vizinhos")
	core.insert(1, Fragment.new(AIR, PASSIVE, 1))
	assert_eq(core.combos(), [FragmentCombo.Kind.SPREADING_FLAMES] as Array[int], "Fogo e Ar")
	core.insert(3, Fragment.new(EvolutionType.Kind.WATER, PASSIVE, 1))
	core.insert(4, Fragment.new(EvolutionType.Kind.ENERGY, PASSIVE, 1))
	core.insert(5, Fragment.new(EvolutionType.Kind.WATER, PASSIVE, 1))
	assert_eq(core.combos().size(), 2, "Água com Energia conta uma vez, em qualquer ordem")
	assert_eq(
		FragmentCombo.of(EvolutionType.Kind.STRENGTH, EvolutionType.Kind.EARTH), 2, "Terra e Força"
	)
	assert_eq(FragmentCombo.of(FIRE, FIRE), FragmentCombo.NONE, "Fogo com Fogo não combina")


func test_resonance_needs_every_slot() -> void:
	var core := FragmentCore.new()
	core.insert(0, Fragment.new(FIRE, PASSIVE, 1))
	core.insert(1, Fragment.new(FIRE, Fragment.Trigger.ON_HIT, 1))
	assert_eq(core.resonance(), EvolutionType.NONE, "com um encaixe vazio, não ressoa")
	core.insert(2, Fragment.new(FIRE, Fragment.Trigger.PERIODIC, 1))
	assert_eq(core.resonance(), FIRE, "todos de Fogo ressoam (CR03)")
	core.remove(2)
	core.insert(2, Fragment.new(AIR, PASSIVE, 1))
	assert_eq(core.resonance(), EvolutionType.NONE, "um tipo diferente quebra")


func test_changed_and_summary() -> void:
	var core := FragmentCore.new()
	var calls := [0]
	core.changed.connect(func() -> void: calls[0] += 1)
	core.insert(0, Fragment.new(FIRE, PASSIVE, 2))
	core.insert(0, Fragment.new(FIRE, PASSIVE, 2))
	core.remove(0)
	assert_eq(calls[0], 2, "avisa só quando muda")
	core.insert(1, Fragment.new(AIR, PASSIVE, 2))
	assert_eq(
		core.summary("Pé de cabra"),
		"Pé de cabra (comum): 1 de 3 encaixes, energia 2 de 5",
		"o resumo do núcleo"
	)


func test_survives_a_trip_through_json() -> void:
	var core := FragmentCore.new(FragmentCore.Rarity.RARE)
	core.insert(1, Fragment.new(FIRE, Fragment.Trigger.ON_HIT, 3))
	core.insert(4, Fragment.new(AIR, PASSIVE, 1))
	var text := JSON.stringify(core.to_dict())
	var problems := PackedStringArray()
	var back := FragmentCore.from_dict(JSON.parse_string(text) as Dictionary, problems)
	assert_eq(problems.size(), 0, "nada é recusado")
	assert_eq(back.rarity, FragmentCore.Rarity.RARE, "a raridade volta")
	assert_eq(back.fragment_at(1).item_id(), &"frag_fogo_ataque_3", "os fragmentos voltam")
	assert_eq(JSON.stringify(back.to_dict()), text, "gravar de novo dá o mesmo texto")
	var bad := PackedStringArray()
	var broken := FragmentCore.from_dict(
		{"rarity": "mitico", "slots": ["frag_fogo_ataque_3", "frag_ar_passivo_3", "xyz"]}, bad
	)
	assert_eq(broken.rarity, FragmentCore.Rarity.COMMON, "raridade inválida vira comum")
	assert_eq(broken.energy_used(), 3, "o que passa da energia fica de fora")
	assert_eq(bad.size(), 3, "e cada problema é apontado")
	var extra := PackedStringArray()
	var long := FragmentCore.from_dict({"rarity": "comum", "slots": ["", "", "", "", ""]}, extra)
	assert_eq(long.slot_count(), 3, "a raridade decide os encaixes")
	assert_eq(extra.size(), 1, "e os encaixes a mais são apontados")


func test_rarity_roll_follows_the_weights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := [0, 0, 0, 0]
	for _try: int in 4000:
		counts[FragmentCore.roll_rarity(rng)] += 1
	assert_true(counts[0] > counts[1] and counts[1] > counts[2], "comum é o mais comum")
	assert_true(counts[3] > 0 and counts[3] < 300, "lendário é raro (RF06.1)")
