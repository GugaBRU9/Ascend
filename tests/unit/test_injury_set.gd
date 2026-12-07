extends TestCase
## SB05: cada ferimento tem um efeito, que vale até ele ser tratado.


func test_no_injuries_change_nothing() -> void:
	var injuries := InjurySet.new()
	assert_true(injuries.is_empty(), "começa sem ferimentos")
	assert_almost(injuries.dodge_recharge_scale(), 1.0, "a esquiva recarrega no tempo normal")
	assert_almost(injuries.attack_damage_scale(), 1.0, "o ataque tem a força normal")
	assert_almost(injuries.charge_time_scale(), 1.0, "o golpe carregado, o tempo normal")
	assert_almost(injuries.max_health_scale(), 1.0, "e a vida máxima é inteira")
	assert_eq(injuries.summary(), "", "sem nada a mostrar")


func test_each_injury_has_its_effect() -> void:
	var injuries := InjurySet.new()
	injuries.add(Injury.Kind.STRAINED_BACK)
	assert_almost(injuries.dodge_recharge_scale(), 1.5, "costas: recarga da esquiva 50% mais lenta")
	assert_almost(injuries.attack_damage_scale(), 1.0, "sem mexer no ataque")
	injuries.add(Injury.Kind.CUT)
	assert_almost(injuries.attack_damage_scale(), 0.8, "corte: ataque 20% mais fraco")
	injuries.add(Injury.Kind.BURN)
	assert_true(injuries.charge_time_scale() > 1.0, "queimadura: golpe carregado mais lento")
	injuries.add(Injury.Kind.SCRATCH)
	assert_almost(injuries.max_health_scale(), 0.9, "arranhão: vida máxima 10% menor")
	assert_eq(injuries.count(), 4, "os quatro podem valer ao mesmo tempo")
	assert_eq(
		injuries.summary(),
		"Costas distendidas · Corte · Queimadura · Arranhão",
		"e aparecem na ordem em que vieram"
	)


func test_an_injury_counts_once_and_ends_when_treated() -> void:
	var injuries := InjurySet.new()
	var changes: Array[int] = [0]
	injuries.changed.connect(func() -> void: changes[0] += 1)
	assert_true(injuries.add(Injury.Kind.CUT), "o primeiro corte entra")
	assert_false(injuries.add(Injury.Kind.CUT), "um segundo corte não soma")
	assert_eq(injuries.count(), 1, "continua um ferimento só")
	assert_true(injuries.remove(Injury.Kind.CUT), "tratado, ele sai")
	assert_false(injuries.remove(Injury.Kind.CUT), "e não há o que tirar de novo")
	assert_almost(injuries.attack_damage_scale(), 1.0, "o ataque volta ao normal")
	assert_eq(changes[0], 2, "só as mudanças de verdade são avisadas")


func test_scratch_lowers_max_health_until_treated() -> void:
	var survivor := Survivor.new(&"teste", "Teste", HealthModel.new(100.0))
	survivor.injuries.add(Injury.Kind.SCRATCH)
	assert_almost(survivor.health.max_health(), 90.0, "com arranhão, a vida máxima cai para 90")
	assert_almost(survivor.health.current, 90.0, "e a vida atual não passa dela")
	survivor.injuries.remove(Injury.Kind.SCRATCH)
	assert_almost(survivor.health.max_health(), 100.0, "tratado, a vida máxima volta")
	assert_almost(survivor.health.current, 90.0, "mas a vida não se recupera sozinha (SB04)")
	assert_false(survivor.is_down(), "e ele segue de pé")


func test_texts_follow_the_requirements_table() -> void:
	assert_eq(Injury.display_name(Injury.Kind.BURN), "Queimadura", "nome")
	assert_eq(Injury.effect_text(Injury.Kind.CUT), "ataque 20% mais fraco", "efeito")
	assert_eq(Injury.treatment_text(Injury.Kind.SCRATCH), "soro e atadura", "tratamento")
	assert_eq(
		Injury.notice("Caio", Injury.Kind.SCRATCH),
		"Caio: arranhão (vida máxima 10% menor)",
		"o aviso diz quem, o quê e o efeito"
	)
	assert_eq(
		Injury.treatments(Injury.Kind.STRAINED_BACK).size(), 2, "costas: dois remédios servem"
	)
	assert_eq(Injury.treatments(Injury.Kind.CUT)[0].size(), 2, "corte: dois itens juntos")


func test_save_round_trip() -> void:
	var injuries := InjurySet.new()
	injuries.add(Injury.Kind.CUT)
	injuries.add(Injury.Kind.SCRATCH)
	var copy := InjurySet.new()
	var problems := PackedStringArray()
	copy.restore(injuries.to_list(), problems)
	assert_eq(copy.kinds(), injuries.kinds(), "os mesmos ferimentos, na mesma ordem")
	copy.restore(["corte", "corte", "inventado", 3], problems)
	assert_eq(copy.count(), 1, "repetidos e desconhecidos ficam de fora")
	assert_eq(problems.size(), 3, "e são apontados")
