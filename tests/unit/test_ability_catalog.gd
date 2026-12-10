extends TestCase
## RF12.4: as 6 habilidades da primeira versão, uma por tipo, todas válidas.


func test_six_valid_abilities_one_per_type() -> void:
	var all := AbilityCatalog.all()
	assert_eq(all.size(), 6, "6 habilidades nesta versão")
	var types := {}
	for ability: AbilityData in all:
		assert_eq(ability.validate().size(), 0, "%s é válida" % ability.display_name)
		assert_false(types.has(ability.type()), "%s tem um tipo só dela" % ability.display_name)
		types[ability.type()] = true
		assert_false(ability.describe().is_empty(), "%s tem descrição" % ability.display_name)
		assert_eq(AbilityCatalog.find(ability.id), ability, "e é achada pelo id")
	assert_eq(AbilityCatalog.for_type(EvolutionType.Kind.FIRE).id, &"labareda", "Fogo: Labareda")
	assert_true(AbilityCatalog.for_type(EvolutionType.Kind.MIND) == null, "Mente não tem")
	assert_true(AbilityCatalog.find(&"nada") == null, "id desconhecido dá nulo")


func test_descriptions_follow_the_power() -> void:
	var flame := AbilityCatalog.find(&"labareda")
	assert_true(flame.describe(1.0).contains("4 de dano por segundo"), "força 1: 4 por segundo")
	assert_true(flame.describe(1.5).contains("6 de dano por segundo"), "força 1,5: 6")
	var shock := AbilityCatalog.find(&"descarga")
	assert_almost(shock.stun_time(10.0), AbilityData.MAX_STUN, "o atordoamento tem teto")


func test_invalid_data_is_rejected() -> void:
	var bad := AbilityData.new()
	bad.type_id = "gelo"
	bad.cooldown = 0.0
	bad.amount = -1.0
	assert_eq(bad.validate().size(), 4, "sem nome, tipo, recarga e valor negativo")
