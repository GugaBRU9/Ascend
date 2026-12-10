extends TestCase
## RF12 e CD04: o que os pontos de cada tipo dão, com retorno decrescente e tetos.

var _state: EvolutionState


func before_each() -> void:
	var tuning := EvolutionTuning.new()
	tuning.start_points = 60
	_state = EvolutionState.new(tuning)


func test_no_points_change_nothing() -> void:
	var bonuses := EvolutionBonuses.from_state(_state)
	assert_almost(bonuses.move_scale, 1.0, "passo normal")
	assert_almost(bonuses.damage_scale, 1.0, "dano normal")
	assert_almost(bonuses.damage_taken_scale, 1.0, "dano recebido normal")
	assert_almost(bonuses.bonus_max_health, 0.0, "vida normal")
	assert_almost(bonuses.cooldown_scale, 1.0, "recarga normal")
	assert_almost(bonuses.ability_power(EvolutionType.Kind.FIRE), 1.0, "força 1")


func test_each_type_does_its_part() -> void:
	_add(EvolutionType.Kind.SPEED, 5)
	_add(EvolutionType.Kind.STRENGTH, 5)
	_add(EvolutionType.Kind.VIGOR, 5)
	_add(EvolutionType.Kind.MIND, 5)
	_add(EvolutionType.Kind.AIR, 5)
	_add(EvolutionType.Kind.EARTH, 5)
	_add(EvolutionType.Kind.FIRE, 5)
	var bonuses := EvolutionBonuses.from_state(_state)
	assert_almost(bonuses.move_scale, 1.125, "Velocidade: metade de 25% com 5 pontos")
	assert_almost(bonuses.recovery_time_scale, 0.875, "e o golpe se recupera mais rápido")
	assert_almost(bonuses.damage_scale, 1.25, "Força: metade de 50%")
	assert_almost(bonuses.bonus_max_health, 30.0, "Vigor: metade de 60 de vida")
	assert_almost(bonuses.damage_taken_scale, 0.925 * 0.925, "Vigor e Terra: defesa")
	assert_almost(bonuses.cooldown_scale, 0.8, "Mente: recarga 20% menor")
	assert_almost(bonuses.dodge_recharge_scale, 0.8, "Ar: esquiva mais rápida")
	assert_almost(bonuses.reach_bonus, 0.2, "e mais alcance")
	assert_almost(bonuses.ability_power(EvolutionType.Kind.FIRE), 1.5, "Fogo: força 1,5")
	assert_almost(bonuses.ability_power(99), 1.0, "tipo inválido: força 1")


func test_stacking_never_reaches_the_cap() -> void:
	_add(EvolutionType.Kind.STRENGTH, 60)
	var bonuses := EvolutionBonuses.from_state(_state)
	assert_true(bonuses.damage_scale < 1.5, "60 pontos em Força não chegam a +50% (CD04)")
	assert_true(bonuses.damage_scale > 1.45, "mas chegam perto")


func _add(kind: int, points: int) -> void:
	for _point: int in points:
		_state.invest(kind)
